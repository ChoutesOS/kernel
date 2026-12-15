# Choutes Kernel: one universal kernel for ChoutesOS (Choutes Project).
# Maintainer: ChoutesOS <admin@choutes.com>
#
# Linux stable + the CachyOS 7.3 patch set + selected linux-tkg patches + the Choutes tuning patch,
# built once for generic x86-64 (no v2/v3/v4, no -march=native), with one scheduler (EEVDF and
# sched_ext). Every pinned upstream is listed in upstream/UPSTREAM.lock and every patch decision in
# integration-manifest/MANIFEST.md.
#
# Packages: linux-choutes and linux-choutes-headers. The NVIDIA module packages for this kernel are
# built right after it by nvidia/scripts/build-nvidia.sh (nvidia-all), signed with this build's key;
# they are add-ons for this one kernel, not other kernel editions.
#
# Build switches (environment):
#   _choutes_jobs=N         make -j value                                               default nproc
#   _extra_trusted_cert=FILE  PEM certificate to build into the kernel's trusted keys (self-builds only,
#                           for example your sbctl db or MOK certificate); empty for ChoutesOS builds
#   _keep_signing_key=yes   leave certs/signing_key.pem in src/ for build-nvidia.sh; only the CI build
#                           script sets this, copies the key to a private temporary folder and then
#                           deletes src/. Default: the key is deleted when packaging ends.

: "${_choutes_jobs:=$(nproc)}"
: "${_keep_signing_key:=no}"
: "${_extra_trusted_cert:=}"

pkgbase=linux-choutes
pkgver=7.3.8
pkgrel=2
_major=7.3
_srcname=linux-${pkgver}
_kernver="${pkgver}-${pkgrel}"
pkgdesc='Choutes Kernel: one generic x86-64 kernel tuned for gaming and the desktop (EEVDF, sched_ext, CachyOS + linux-tkg)'
arch=('x86_64')
url="https://github.com/ChoutesOS/kernel"
license=('GPL-2.0-only')
options=('!strip' '!debug' '!lto')
makedepends=(bc binutils cpio gettext glibc libelf libgcc openssl 'pahole>=1:1.28' perl python
             rust rust-bindgen rust-src tar xxhash xz zlib zstd
             clang llvm lld)

source=("https://cdn.kernel.org/pub/linux/kernel/v${pkgver%%.*}.x/${_srcname}.tar.xz"
        "https://cdn.kernel.org/pub/linux/kernel/v${pkgver%%.*}.x/${_srcname}.tar.sign")
# sha256 of linux-7.3.8.tar.xz as published in kernel.org's signed sha256sums.asc. The .sign file is
# checked by makepkg against the stable maintainers' keys below, so a wrong sum fails the build.
sha256sums=('92e118f37ec9971bb20f91144cc5907fac4af7899f60109681ce2462e0e22eec'
            'SKIP')
validpgpkeys=(
  'ABAF11C65A2970B130ABE3C479BE3E4300411886'  # Linus Torvalds
  '647F28654894E3BD457199BE38DBBDC86092693E'  # Greg Kroah-Hartman
)

BUILD_FLAGS=(LLVM=1 LLVM_IAS=1)

export KBUILD_BUILD_HOST=choutes
export KBUILD_BUILD_USER="$pkgbase"
export KBUILD_BUILD_TIMESTAMP="$(date -Ru${SOURCE_DATE_EPOCH:+d @$SOURCE_DATE_EPOCH})"

_repo() { printf '%s' "${startdir}"; }

_check_sums() {  # verify a SHA256SUMS file from this repository
  ( cd "$1" && sha256sum --quiet -c SHA256SUMS ) || { error "checksum mismatch in $1"; return 1; }
}

prepare() {
  local repo; repo="$(_repo)"

  cd "$_srcname"

  echo "-$pkgrel" > localversion.10-pkgrel
  echo "${pkgbase#linux}" > localversion.20-pkgname

  msg2 "Applying the Choutes patch series"
  _check_sums "$repo/kernel/patches/${_major}"
  "$repo/kernel/scripts/apply-patches.sh" "$PWD" "$repo/kernel/patches/${_major}"

  msg2 "Setting the config (kernel/config/config.x86_64)"
  cp "$repo/kernel/config/config.x86_64" .config
  if [ -n "$_extra_trusted_cert" ]; then
    install -m644 "$_extra_trusted_cert" certs/choutes-extra-trusted.pem
    scripts/config --set-str SYSTEM_TRUSTED_KEYS certs/choutes-extra-trusted.pem
    msg2 "Building in the extra trusted certificate $_extra_trusted_cert"
  fi
  make "${BUILD_FLAGS[@]}" olddefconfig
  # The committed config must not change on this toolchain except for toolchain version lines.
  diff -u <(grep -v -E '_VERSION=|_VERSION_TEXT=' "$repo/kernel/config/config.x86_64") \
          <(grep -v -E '_VERSION=|_VERSION_TEXT=' .config) || warning "config differs from the committed config (see diff above)"
  "$repo/kernel/scripts/verify-config.sh" .config

  make -s kernelrelease > version
  msg2 "Prepared $pkgbase version $(<version)"
}

build() {
  cd "$_srcname"
  make "${BUILD_FLAGS[@]}" -j"${_choutes_jobs}" all

}

# Removes the private half of the build key once nothing else needs it. The key is never packaged.
_forget_signing_key() {
  [ "$_keep_signing_key" = "yes" ] && { warning "keeping the build signing key (private build)"; return 0; }
  local f="$srcdir/$_srcname/certs/signing_key.pem"
  [ -f "$f" ] && { shred -u "$f" 2>/dev/null || rm -f "$f"; }
  msg2 "Build signing key removed"
}

_package() {
  pkgdesc="The Choutes Kernel and modules (one generic x86-64 kernel for gaming and the desktop)"
  depends=(coreutils kmod initramfs)
  optdepends=('wireless-regdb: to set the correct wireless channels of your country'
              'linux-firmware: firmware images needed for some devices'
              'scx-scheds: sched_ext schedulers (scx_lavd, scx_bpfland, ...) loadable at run time'
              'choutes-kernel-tools: Secure Boot signing (choutes-secureboot), nvidia-detect')
  provides=(WIREGUARD-MODULE KSMBD-MODULE NTSYNC-MODULE ADIOS-MODULE)
  # The one kernel of ChoutesOS: computers with the earlier ChoutesOS kernels move to it on update.
  # No conflicts: the ChoutesOS update can install it next to an earlier kernel, check that it is
  # complete, and only then remove the earlier one.
  replaces=(linux-choutesproject linux-choutesproject-lts)
  backup=(etc/choutes-kernel/keep.conf)

  cd "$_srcname"
  local modulesdir="$pkgdir/usr/lib/modules/$(<version)"

  install -Dm644 "$(make -s image_name)" "$modulesdir/vmlinuz"
  echo "$pkgbase" | install -Dm644 /dev/stdin "$modulesdir/pkgbase"

  ZSTD_CLEVEL=19 make "${BUILD_FLAGS[@]}" INSTALL_MOD_PATH="$pkgdir/usr" INSTALL_MOD_STRIP=1 \
    DEPMOD=/doesnt/exist modules_install
  rm -f "$modulesdir"/build

  # Keep the previous kernel bootable until the new one has booted once (packaging/linux-choutes).
  local repo; repo="$(_repo)"
  install -Dm755 "$repo/packaging/linux-choutes/choutes-kernel-keep" "$pkgdir/usr/lib/choutes-kernel/choutes-kernel-keep"
  install -Dm644 -t "$pkgdir/usr/share/libalpm/hooks" "$repo"/packaging/linux-choutes/*.hook
  install -Dm644 -t "$pkgdir/usr/lib/systemd/system" \
    "$repo/packaging/linux-choutes/choutes-kernel-boot-ok.service" \
    "$repo/packaging/linux-choutes/choutes-kernel-boot-ok.timer"
  install -dm755 "$pkgdir/usr/lib/systemd/system/timers.target.wants"
  ln -s ../choutes-kernel-boot-ok.timer "$pkgdir/usr/lib/systemd/system/timers.target.wants/"
  install -Dm644 "$repo/packaging/linux-choutes/keep.conf" "$pkgdir/etc/choutes-kernel/keep.conf"

  # The public half of the build key, so that users can check module signatures.
  install -Dm644 certs/signing_key.x509 "$pkgdir/usr/share/choutes-kernel/keys/build-$(<version).x509"
}

_package-headers() {
  pkgdesc="Headers and scripts for building modules (DKMS) for the Choutes Kernel"
  depends=(binutils glibc libelf libgcc openssl 'pahole>=1:1.28' xxhash zlib zstd clang llvm lld "$pkgbase")
  provides=(LINUX-HEADERS)
  replaces=(linux-choutesproject-headers linux-choutesproject-lts-headers)

  cd "$_srcname"
  local builddir="$pkgdir/usr/lib/modules/$(<version)/build"

  install -Dt "$builddir" -m644 .config Makefile Module.symvers System.map localversion.* version vmlinux
  install -Dt "$builddir/kernel" -m644 kernel/Makefile
  install -Dt "$builddir/arch/x86" -m644 arch/x86/Makefile
  cp -t "$builddir" -a scripts
  ln -srt "$builddir" "$builddir/scripts/gdb/vmlinux-gdb.py"
  install -Dt "$builddir/tools/objtool" tools/objtool/objtool
  [ -f tools/bpf/resolve_btfids/resolve_btfids ] && \
    install -Dt "$builddir/tools/bpf/resolve_btfids" tools/bpf/resolve_btfids/resolve_btfids

  cp -t "$builddir" -a include
  cp -t "$builddir/arch/x86" -a arch/x86/include
  install -Dt "$builddir/arch/x86/kernel" -m644 arch/x86/kernel/asm-offsets.s
  install -Dt "$builddir/drivers/md" -m644 drivers/md/*.h
  install -Dt "$builddir/net/mac80211" -m644 net/mac80211/*.h
  install -Dt "$builddir/drivers/media/i2c" -m644 drivers/media/i2c/msp3400-driver.h
  install -Dt "$builddir/drivers/media/usb/dvb-usb" -m644 drivers/media/usb/dvb-usb/*.h
  install -Dt "$builddir/drivers/media/dvb-frontends" -m644 drivers/media/dvb-frontends/*.h
  install -Dt "$builddir/drivers/media/tuners" -m644 drivers/media/tuners/*.h
  install -Dt "$builddir/drivers/iio/common/hid-sensors" -m644 drivers/iio/common/hid-sensors/*.h
  find . -name 'Kconfig*' -exec install -Dm644 {} "$builddir/{}" \;

  compgen -G "rust/*.rmeta" >/dev/null && install -Dt "$builddir/rust" -m644 rust/*.rmeta
  compgen -G "rust/*.so" >/dev/null && install -Dt "$builddir/rust" rust/*.so
  if [ -d rust/kernel ]; then
    while IFS= read -r -d "" _gen; do install -Dm644 "$_gen" "$builddir/$_gen"; done \
      < <(find rust -type f -name 'generated_*.rs' -print0)
  fi

  make "${BUILD_FLAGS[@]}" INSTALL_MOD_PATH="$pkgdir/usr" vdso_install link=  # LLVM flags as in linux-tkg 7b11db2

  local a; for a in "$builddir"/arch/*/; do [[ $a = */x86/ ]] || rm -r "$a"; done
  rm -rf "$builddir/Documentation"
  find -L "$builddir" -type l -delete
  find "$builddir" -type f -name '*.o' -delete

  local file
  while read -rd '' file; do
    case "$(file -Sib "$file")" in
      application/x-sharedlib\;*)      strip $STRIP_SHARED "$file" ;;
      application/x-archive\;*)        strip $STRIP_STATIC "$file" ;;
      application/x-executable\;*)     strip $STRIP_BINARIES "$file" ;;
      application/x-pie-executable\;*) strip $STRIP_SHARED "$file" ;;
    esac
  done < <(find "$builddir" -type f -perm -u+x ! -name vmlinux -print0)
  strip $STRIP_STATIC "$builddir/vmlinux"

  # Never ship any private key in the headers (DKMS signs with the computer's own MOK instead).
  if find "$builddir" -name '*.pem' -o -name 'signing_key*' | grep -q .; then
    error "a key file reached the headers package"; return 1
  fi

  mkdir -p "$pkgdir/usr/src"
  ln -sr "$builddir" "$pkgdir/usr/src/$pkgbase"
}

_package-tools() {
  pkgdesc="Choutes Kernel tools: Secure Boot signing (choutes-secureboot), NVIDIA driver advice and diagnostics"
  depends=(bash openssl)
  optdepends=('sbsigntools: sign kernels for shim/MOK'
              'mokutil: enroll this computer'"'"'s Machine Owner Key with shim'
              'sbctl: sign with your own Secure Boot keys'
              'systemd-ukify: build unified kernel images'
              'python: exact NVIDIA GPU matching from supported-gpus.json'
              'pciutils: GPU list in choutes-nvidia-diag')
  backup=(etc/choutes-secureboot.conf)
  local repo; repo="$(_repo)"
  install -Dm755 "$repo/secure-boot/signing/choutes-secureboot" "$pkgdir/usr/bin/choutes-secureboot"
  install -Dm644 "$repo/secure-boot/hooks/91-choutes-secureboot.hook" "$pkgdir/usr/share/libalpm/hooks/91-choutes-secureboot.hook"
  install -Dm644 /dev/null "$pkgdir/etc/choutes-secureboot.conf"
  install -Dm644 "$repo/nvidia/dkms/choutes-mok.conf" "$pkgdir/usr/share/choutes-kernel/dkms/choutes-mok.conf"
  install -Dm755 "$repo/nvidia/scripts/nvidia-detect" "$pkgdir/usr/bin/nvidia-detect"
  install -Dm755 "$repo/nvidia/scripts/choutes-nvidia-diag" "$pkgdir/usr/bin/choutes-nvidia-diag"
  install -Dm755 "$repo/nvidia/hooks/choutes-nvidia-initramfs" "$pkgdir/usr/lib/choutes-kernel/choutes-nvidia-initramfs"
  install -Dm644 "$repo/nvidia/hooks/90-choutes-nvidia-initramfs.hook" "$pkgdir/usr/share/libalpm/hooks/90-choutes-nvidia-initramfs.hook"
  install -Dm644 -t "$pkgdir/usr/share/doc/choutes-kernel" "$repo"/docs/*.md "$repo"/secure-boot/documentation/*.md
}

pkgname=("$pkgbase" "$pkgbase-headers" "choutes-kernel-tools")

for _p in "${pkgname[@]}"; do
  eval "package_$_p() {
    $(declare -f "_package${_p#$pkgbase}" 2>/dev/null || declare -f _package-tools)
    $( [ "$_p" = choutes-kernel-tools ] && echo _package-tools || echo "_package${_p#$pkgbase}" )
    # The last package of the run removes the private build key.
    [ \"$_p\" = \"${pkgname[-1]}\" ] && _forget_signing_key || true
  }"
done
