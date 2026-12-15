#!/usr/bin/env bash
# Builds the NVIDIA drivers for the Choutes Kernel with nvidia-all (Frogging-Family), right after the
# kernel, inside the same Arch build container.
#   nvidia/scripts/build-nvidia.sh OUT KEYDIR
#     OUT     folder with linux-choutes and linux-choutes-headers packages; NVIDIA packages are added
#     KEYDIR  private temporary folder with signing_key.pem and signing_key.x509 of this kernel build
# Adapted from the earlier scripts/nvidia.sh (ChoutesOS tkg builds, in git history). Differences: one kernel (linux-choutes),
# pinned driver versions from nvidia/versions.conf instead of "newest of the series", DSC/DP fixes
# on (_dsc_dp_fix), and the CachyOS 580xx fixes as nvidia-all user patches.
# The NVIDIA driver itself is downloaded from NVIDIA by nvidia-all; nothing of it is stored here.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT="${1:?usage: build-nvidia.sh OUT KEYDIR}"
KEYDIR="${2:?usage: build-nvidia.sh OUT KEYDIR}"
PKGBASE=linux-choutes
NV_COMMIT="$(awk '$1=="nvidia-all"{print $4}' "$ROOT/upstream/UPSTREAM.lock")"
[ -s "$KEYDIR/signing_key.pem" ] && [ -s "$KEYDIR/signing_key.x509" ] || { echo "kernel signing key missing" >&2; exit 2; }

kpkg="$(ls "$OUT/$PKGBASE"-[0-9]*.pkg.tar.zst | head -n 1)"
hpkg="$(ls "$OUT/$PKGBASE"-headers-[0-9]*.pkg.tar.zst | head -n 1)"
sudo pacman -U --noconfirm --assume-installed initramfs "$kpkg" "$hpkg" >/dev/null
KVER="$(pacman -Q "$PKGBASE" | awk '{print $2}')"
echo "NVIDIA drivers for $PKGBASE $KVER"

mkdir -p "$OUT/nvidia-logs"
grep -v '^#' "$ROOT/nvidia/versions.conf" | while read -r series version kind _; do
  [ -n "${series:-}" ] || continue
  echo "== NVIDIA $version ($kind modules)"
  W="$(mktemp -d)/nvidia-all"
  git clone -q https://github.com/Frogging-Family/nvidia-all.git "$W"
  git -C "$W" -c advice.detachedHead=false checkout -q "$NV_COMMIT"
  # Choutes user patches for this series live in nvidia/patches/<series>xx (for example 580xx);
  # nvidia-all reads them from nvidia<series>-all-userpatches.
  if [ -d "$ROOT/nvidia/patches/${series}xx" ]; then
    mkdir -p "$W/nvidia${series}-all-userpatches"
    for p in "$ROOT/nvidia/patches/${series}xx"/*.patch; do cp "$p" "$W/nvidia${series}-all-userpatches/$(basename "${p%.patch}").mypatch"; done
  fi
  cat >> "$W/customization.cfg" <<CFG

# ---- Choutes Kernel ----
_EXT_CONFIG_PATH=""
_distro="Arch"
_driver_branch="regular"
_driver_version="$version"
_open_source_modules="$([ "$kind" = open ] && echo true || echo false)"
_dkms="false"
_set_default="true"
_series_in_pkgname="true"
_kerneloverride="$PKGBASE"
_module_signing="true"
_module_signing_key="$KEYDIR/signing_key.pem"
_module_signing_cert="$KEYDIR/signing_key.x509"
_abort_on_patch_error="true"
_user_patches="true"
_user_patches_no_confirm="true"
_dsc_dp_fix="$([ "$kind" = open ] && echo true || echo false)"
_lib32="true"
_opencl="true"
_nvsettings="true"
_flatpak="false"
_blacklist_nouveau="true"
_only_update_if_newer="false"
_local_package_storing="false"
_nvidia_patch_enc_fbc="false"
CFG
  # The module package needs exactly this kernel release.
  grep -q 'depends=("${_kernel_pkgname}" "${_branchname}-utils-tkg=${pkgver}")' "$W/PKGBUILD"
  sed -i "s|depends=(\"\${_kernel_pkgname}\" \"\${_branchname}-utils-tkg=\${pkgver}\")|depends=(\"\${_kernel_pkgname}=$KVER\" \"\${_branchname}-utils-tkg=\${pkgver}\")|" "$W/PKGBUILD"
  # Release 305: the module packages replace those of the earlier ChoutesOS kernels, so that
  # computers that had them move to linux-choutes with their NVIDIA driver on update.
  grep -qx 'pkgrel="${_pkgrel}"' "$W/PKGBUILD"
  sed -i 's|^pkgrel="${_pkgrel}"$|pkgrel=305|' "$W/PKGBUILD"
  [ "$(grep -c '^    _nv_install "${_kernel}"$' "$W/PKGBUILD")" = 1 ]
  sed -i '/^    _nv_install "${_kernel}"$/i\    replaces=("linux-choutesproject-${__branchname}-tkg" "linux-choutesproject-lts-${__branchname}-tkg")' "$W/PKGBUILD"
  dest="$W/pkgs"; mkdir -p "$dest"
  # makepkg -s downloads the build tools of nvidia-all from the Arch archive, which drops
  # connections when it is busy. Exit code 8 means only that this download failed (nothing was
  # built yet), so it is tried again, up to five times.
  for try in 1 2 3 4 5; do
    rc=0; (cd "$W" && PKGDEST="$dest" makepkg -s --noconfirm --nosign </dev/null) || rc=$?
    [ "$rc" = 8 ] && [ "$try" -lt 5 ] || break
    echo "the build tools could not be downloaded (try $try), trying again" >&2; sleep $((try * 30))
  done
  [ -d "$W/logs" ] && tar -C "$W/logs" -czf "$OUT/nvidia-logs/nvidia-$series.tar.gz" .
  [ "$rc" = 0 ] || { echo "NVIDIA $version could not be built for $PKGBASE" >&2; exit 1; }
  # Each Choutes user patch must have been applied to the kernel modules of this kernel.
  # nvidia-all logs a failed user patch but goes on, so read what patch(1) wrote for each one.
  for p in "$W/nvidia${series}-all-userpatches"/*.mypatch; do
    [ -e "$p" ] || continue
    out="$(awk -v name="$(basename "$p")" '
      index($0, "[PATCH] Applying user patch " name " on nvidia-closed-kernel-") || index($0, "[PATCH] Applying user patch " name " on nvidia-open") { on = 1; seen = 1; next }
      /^\[/ { on = 0 }
      on { print }
      END { if (!seen) print "NOT-LOGGED" }' "$W/logs/prepare.log.txt")"
    if [ "$out" = NOT-LOGGED ] || ! grep -q '^patching file' <<<"$out" \
       || grep -qiE 'FAILED|can.t find file|previously applied|malformed|No file to patch' <<<"$out"; then
      echo "FAIL  user patch $(basename "$p") was not applied cleanly:" >&2; printf '%s\n' "$out" >&2; exit 1
    fi
    echo "ok    user patch $(basename "$p") applied"
  done
  # Every module must carry a signature of this kernel's build key.
  mod="$(ls "$dest/$PKGBASE"-nvidia-*.pkg.tar.zst | head -n 1)"
  chk="$(mktemp -d)"; bsdtar -xf "$mod" -C "$chk" usr/lib/modules
  want="$(openssl x509 -inform DER -in "$KEYDIR/signing_key.x509" -noout -subject | sed 's/.*CN *= *//')"
  n=0
  while IFS= read -r ko; do
    case "$ko" in *.zst) zstd -qdc "$ko" > "$chk/x.ko" ;; *.xz) xz -dc "$ko" > "$chk/x.ko" ;; *) cp "$ko" "$chk/x.ko" ;; esac
    signer="$(modinfo -F signer "$chk/x.ko" 2>/dev/null || true)"
    [ -n "$signer" ] || { echo "FAIL  $(basename "$ko") is not signed" >&2; exit 1; }
    [ "$signer" = "$want" ] || echo "note  $(basename "$ko") signer '$signer' (build key CN '$want')"
    n=$((n + 1))
  done < <(find "$chk" -name 'nvidia*.ko*')
  rm -rf "$chk"
  [ "$n" -gt 0 ] || { echo "FAIL  no NVIDIA module in $(basename "$mod")" >&2; exit 1; }
  echo "ok    $n NVIDIA modules signed for $PKGBASE $KVER"
  cp "$dest"/*.pkg.tar.zst "$OUT/"
  echo "$series $version $kind" >> "$OUT/nvidia-versions.txt"
  rm -rf "$(dirname "$W")"
done
