#!/usr/bin/env bash
# Runs inside the archlinux:base-devel container of .github/workflows/choutes-kernel.yml (as root).
# Builds linux-choutes + headers + tools with the top-level PKGBUILD, boots it in QEMU, builds the
# NVIDIA packages with the same (throw-away) build key, deletes that key, and checks that no private
# key reached any package.
#   kernel/scripts/ci-inside.sh OUT [nvidia=yes|no] [qemu=yes|no]
set -euo pipefail
ROOT=/src
OUT="${1:?out dir}"; NVIDIA="${2:-yes}"; QEMU="${3:-yes}"
. "$ROOT/kernel/scripts/ci-setup.sh"
mkdir -p "$OUT" && chown builder "$OUT"

# The kernel. makepkg checks the kernel.org tarball against its sha256 and its PGP signature.
sudo -u builder bash -euo pipefail <<EOS
export HOME=/home/builder SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-}" $CCACHE_ENV
[ -z "${CCACHE_ENV}" ] || ccache -z >/dev/null
gpg --batch --locate-keys torvalds@kernel.org gregkh@kernel.org
cd "$ROOT"
BUILDDIR="$WORK" PKGDEST="$OUT" SRCDEST="$WORK/srcdest" _keep_signing_key=yes makepkg --noconfirm --nodeps --holdver
[ -z "${CCACHE_ENV}" ] || ccache -s
EOS
SRC="$WORK/linux-choutes/src/linux-7.3.8"
cp "$SRC/.config" "$OUT/config-linux-choutes"
"$ROOT/kernel/scripts/verify-config.sh" "$SRC/.config" "$SRC" | tee "$OUT/verify-config.txt"

if [ "$QEMU" = yes ]; then
  sudo -u builder env HOME=/home/builder "$ROOT/kernel/tests/qemu-test.sh" "$SRC" "$WORK/qemu" || true
  cp "$WORK/qemu/results.txt" "$OUT/qemu-results.txt"
  tar -C "$WORK/qemu" -czf "$OUT/qemu-logs.tar.gz" logs
  grep -q '^FAIL' "$OUT/qemu-results.txt" && { echo "QEMU boot test failed"; exit 1; }
  # What the OVMF Secure Boot test on the runner needs (a build-dir-like layout, no keys).
  install -Dm644 "$SRC/arch/x86/boot/bzImage" "$OUT/sbtest/arch/x86/boot/bzImage"
  install -Dm644 "$SRC/include/config/kernel.release" "$OUT/sbtest/include/config/kernel.release"
  install -Dm644 "$WORK/qemu/initramfs.zstd" "$OUT/sbtest/initramfs.zstd"
fi

# Move the private build key to a root-only temporary folder, then remove every other copy.
KEYDIR="$(mktemp -d)"; chmod 700 "$KEYDIR"
trap 'shred -u "$KEYDIR"/* 2>/dev/null; rm -rf "$KEYDIR"' EXIT
install -m600 "$SRC/certs/signing_key.pem" "$KEYDIR/"; install -m644 "$SRC/certs/signing_key.x509" "$KEYDIR/"
shred -u "$SRC/certs/signing_key.pem"
if [ "$NVIDIA" = yes ]; then
  chown -R builder "$KEYDIR"
  sudo -u builder env HOME=/home/builder "$ROOT/nvidia/scripts/build-nvidia.sh" "$OUT" "$KEYDIR"
fi
shred -u "$KEYDIR/signing_key.pem"
rm -rf "$WORK/linux-choutes/src"

# No private key in any package or file that leaves this container.
leak=0
for p in "$OUT"/*.pkg.tar.zst; do
  if bsdtar -xOf "$p" 2>/dev/null | grep -aq -- '-----BEGIN [A-Z ]*PRIVATE KEY-----'; then echo "LEAK  private key in $(basename "$p")"; leak=1; fi
done
grep -rlaq -- '-----BEGIN [A-Z ]*PRIVATE KEY-----' "$OUT" --exclude='*.pkg.tar.zst' && { echo "LEAK  private key in $OUT"; leak=1; }
[ "$leak" = 0 ] && echo "ok    no private key in the artifacts" || exit 1
(cd "$OUT" && sha256sum *.pkg.tar.zst > SHA256SUMS && cat SHA256SUMS)
