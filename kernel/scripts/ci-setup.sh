#!/usr/bin/env bash
# Sourced by ci-inside.sh and ci-shard.sh inside the archlinux:base-devel container (as root).
# Pins pacman to the Arch archive day in SNAPSHOT (so every CI job gets the very same compiler),
# installs the build tools and makes the unprivileged user "builder" that runs makepkg.
SNAPSHOT="$(cat "$ROOT/SNAPSHOT")"
# The same archive day from the Arch Linux Archive and its official mirrors: when one server drops
# a connection, pacman takes the file from the next one. Every package is checked against its
# signature, whichever server sent it.
{
  echo "Server = https://archive.archlinux.org/repos/$SNAPSHOT/\$repo/os/\$arch"
  echo "Server = https://europe.archive.pkgbuild.com/repos/$SNAPSHOT/\$repo/os/\$arch"
  echo "Server = https://america.archive.pkgbuild.com/repos/$SNAPSHOT/\$repo/os/\$arch"
  echo "Server = https://asia.archive.pkgbuild.com/repos/$SNAPSHOT/\$repo/os/\$arch"
} > /etc/pacman.d/mirrorlist
sed -i 's/^#\?ParallelDownloads.*/ParallelDownloads = 5/' /etc/pacman.conf
# The archive is slow when many CI jobs start at once: no low-speed timeout, and up to five tries
# (every package is still checked against its signature).
grep -q '^DisableDownloadTimeout' /etc/pacman.conf || sed -i '/^\[options\]/a DisableDownloadTimeout' /etc/pacman.conf
retry() { local n; for n in 1 2 3 4 5; do "$@" && return 0; echo "try $n failed: $*" >&2; sleep $((n * 20)); done; return 1; }
pacman-key --init >/dev/null; pacman-key --populate archlinux >/dev/null
retry pacman -Syyuu --noconfirm --needed archlinux-keyring >/dev/null
retry pacman -S --noconfirm --needed base-devel git sudo bc cpio gettext libelf pahole perl python tar xxhash xz zstd \
  openssl clang llvm lld rust rust-bindgen rust-src libarchive curl kmod gnupg ccache \
  qemu-system-x86 busybox lz4 lzop bzip2 >/dev/null
id builder >/dev/null 2>&1 || useradd -m builder
# pacman for makepkg -s; sign-file because nvidia-all always signs its modules through sudo
# (nvidia-all-config/run-root), even when the key is readable by the build user.
echo "builder ALL=(ALL) NOPASSWD: /usr/bin/pacman, /usr/lib/modules/*/build/scripts/sign-file" > /etc/sudoers.d/builder
chmod 440 /etc/sudoers.d/builder
chown -R builder "$ROOT"
WORK=/home/builder/work; install -d -o builder "$WORK"

# Compiler cache shared between the CI jobs of one run (see docs/ci.md). The compile jobs fill it,
# the build job starts from all of them. Same container paths and the same pinned compiler in every
# job, so the cache keys match. Only compiler output is cached; nothing in it is secret.
CCACHE_ENV=""
if [ -d /ccache ]; then
  for c in clang clang++; do ln -sf /usr/bin/ccache "/usr/lib/ccache/bin/$c"; done
  chown -R builder /ccache
  CCACHE_ENV="CCACHE_DIR=/ccache CCACHE_MAXSIZE=40G CCACHE_SLOPPINESS=include_file_mtime,include_file_ctime,time_macros,locale"
  sed -i 's/^BUILDENV=(\(.*\)!ccache/BUILDENV=(\1ccache/' /etc/makepkg.conf
  grep '^BUILDENV' /etc/makepkg.conf
fi

# Packages built by CI name the ChoutesOS project as their packager.
sed -i 's/^#\?PACKAGER=.*/PACKAGER="ChoutesOS <admin@choutes.com>"/' /etc/makepkg.conf
