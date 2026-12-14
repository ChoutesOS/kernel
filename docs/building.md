# Building Choutes Kernel

## On Arch Linux / ChoutesOS
```
sudo pacman -S --needed base-devel bc cpio gettext git libelf pahole perl python tar xz zstd \
  clang lld llvm rust rust-src rust-bindgen
git clone -b choutes-kernel https://github.com/ChoutesOS/choutesos-kernel
cd choutesos-kernel
gpg --locate-keys torvalds@kernel.org gregkh@kernel.org
makepkg -s
```
pahole 1.28 or newer is needed (Arch ships newer): pahole 1.25 fails to generate BTF for the
kernel's Rust and Clang 20 debug info ("Error emitting BTF type"), which was hit and fixed during
testing.

This builds `linux-choutes`, `linux-choutes-headers` and `choutes-kernel-tools`. Install with
`sudo pacman -U linux-choutes-*.pkg.tar.zst choutes-kernel-tools-*.pkg.tar.zst`. Your current
kernels (including the LTS kernel) stay installed; GRUB lists the new one after `grub-mkconfig`.

`prepare()` checks the patch checksums, applies `kernel/patches/7.3/series`, uses
`kernel/config/config.x86_64` and runs `kernel/scripts/verify-config.sh`, which fails the build if
the CPU baseline, scheduler or Secure Boot settings are wrong.

Options (environment variables for `makepkg`):
- `_extra_trusted_cert=/path/cert.pem`: build your own certificate into the kernel.
- `_keep_signing_key=yes`: keep `certs/signing_key.pem` in `src/` after the build (for signing extra
  modules right away). Default: it is shredded.

NVIDIA: `nvidia/scripts/build-nvidia.sh <out> <keydir>` (see `nvidia/packaging/README.md`).

## Changing the configuration
Edit `kernel/config/choutes.config`, then
`kernel/scripts/make-config.sh <patched tree> kernel/config/config.x86_64` and commit both.

## CI
`.github/workflows/choutes-kernel.yml` checks the patches, builds in an Arch container, runs the
QEMU and OVMF tests and keeps unsigned packages as workflow artifacts for 14 days. It publishes
nothing. `.github/workflows/choutes-kernel-sign.yml` is started by hand, uses the `package-signing`
environment's secrets to add detached GPG signatures, and also publishes nothing.
