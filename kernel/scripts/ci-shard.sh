#!/usr/bin/env bash
# One compile job of .github/workflows/choutes-kernel.yml, inside archlinux:base-devel (as root).
# Prepares the kernel exactly as the PKGBUILD does (makepkg --nobuild: sources, patches, config),
# then compiles only the given source folders with ccache. The build job later builds the whole
# kernel from the merged caches. Nothing is packaged here and no signing key leaves the job.
#   kernel/scripts/ci-shard.sh "drivers/gpu/ ..."
set -euo pipefail
ROOT=/src
DIRS="${1:?folders to compile}"
. "$ROOT/kernel/scripts/ci-setup.sh"
[ -n "$CCACHE_ENV" ] || { echo "no /ccache mounted" >&2; exit 2; }

sudo -u builder bash -euo pipefail <<EOS
export HOME=/home/builder SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-}" $CCACHE_ENV
gpg --batch --locate-keys torvalds@kernel.org gregkh@kernel.org
cd "$ROOT"
BUILDDIR="$WORK" SRCDEST="$WORK/srcdest" makepkg --noconfirm --nodeps --holdver --nobuild
cd "$WORK/linux-choutes/src/linux-7.3.8"
export PATH="/usr/lib/ccache/bin:\$PATH"
export KBUILD_BUILD_HOST=choutes KBUILD_BUILD_USER=linux-choutes
ccache -z >/dev/null
make LLVM=1 LLVM_IAS=1 -j"\$(nproc)" prepare
# -k: a folder that needs something only the full build makes (Rust drivers) is left to that build.
make LLVM=1 LLVM_IAS=1 -k -j"\$(nproc)" $DIRS || echo "some objects were left to the build job"
ccache -s
EOS
# The build key made by "make prepare" is not needed here and must not linger.
find "$WORK" -name 'signing_key.pem' -exec shred -u {} + 2>/dev/null || true
