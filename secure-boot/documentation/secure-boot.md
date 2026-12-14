# Secure Boot with the Choutes Kernel

Secure Boot here is part of the product, not an add-on. All of it runs on the user's own
computer, with keys made on that computer. Nothing in this repository, its CI or its packages holds
a private key, and nothing enrolls keys or changes firmware or the boot loader without the user
typing `yes`.

## What the kernel itself does
- **Every module in the package is signed** (`CONFIG_MODULE_SIG_ALL`, SHA-512, ECDSA). The key is
  made fresh for each build by the kernel build, used, and shredded. Only its public certificate is
  kept (built into the kernel and shipped as `/usr/share/choutes-kernel/keys/build-<release>.x509`).
- **Signed modules are not required by default** (`MODULE_SIG_FORCE` off), so DKMS modules
  (NVIDIA, VirtualBox, v4l2loopback) keep working on computers without Secure Boot.
- **Lockdown:** the LSM is built in (`lockdown=integrity` or `confidentiality` on the command line);
  it is not forced on, because forced lockdown breaks hibernation and some tools.
- **Keys trusted for modules:** the built-in build key; the secondary keyring; the machine
  keyring (MOK keys when shim says to trust them, see below); the platform keyring and the dbx
  blacklist from UEFI (`CONFIG_LOAD_UEFI_KEYS`, `CONFIG_SYSTEM_BLACKLIST_KEYRING`).
- `kexec` only loads signed kernels when lockdown is on (`CONFIG_KEXEC_SIG`).
- The kernel is an EFI stub (`CONFIG_EFI_STUB`), so it can be signed directly or put into a UKI.

## Two ways to boot with Secure Boot on

### 1. shim + MOK (recommended; works with the Microsoft keys already in the firmware)
```
sudo pacman -S shim-signed mokutil sbsigntools    # shim-signed is in the AUR on Arch
sudo choutes-secureboot mok-setup --enroll         # makes this computer's key, asks to enroll it
# reboot: MokManager asks for the password you set; choose "Enroll MOK"
sudo choutes-secureboot sign --mode shim           # signs /boot/vmlinuz-linux-choutes with the MOK
```
`mok-setup --enroll` also runs `mokutil --trust-mok`. Linux puts MOK keys into the machine keyring
(trusted for modules) **only** when shim sets `MokListTrustedRT`, which `--trust-mok` asks for
(shim 15.6 or newer). Without it, MOK-signed DKMS modules load only with signature enforcement off.

GRUB must be started by shim (`shimx64.efi` -> `grubx64.efi`) and GRUB itself must be signed for
the MOK, or use GRUB's `shim_lock` module. The ChoutesOS installer decides how GRUB is installed;
this package does not reinstall GRUB.

### 2. Your own platform keys with sbctl (full control, no Microsoft keys needed)
```
sudo sbctl create-keys
sudo sbctl enroll-keys -m        # -m keeps Microsoft's keys (needed for many GPU option ROMs)
sudo choutes-secureboot sign --mode sbctl
```
Kernel images are then trusted through db. **DKMS modules are not**: Linux does not trust db
keys for modules. For NVIDIA DKMS with signature enforcement on, also do the shim + MOK steps,
or use the prebuilt `linux-choutes-nvidia-*` packages, whose modules are signed with the kernel's
own build key.

## Signing on every upgrade
Set `SIGN_ON_UPGRADE=yes` in `/etc/choutes-secureboot.conf` (written by `sign`). The pacman hook
`91-choutes-secureboot.hook` then re-signs the kernel and the previous kernel after each upgrade,
after mkinitcpio has rebuilt the initramfs. The NVIDIA hook regenerates the initramfs when NVIDIA
modules are in `MODULES=`.

## Unified kernel image (UKI)
`sudo choutes-secureboot uki --out /boot/EFI/Linux/choutes.efi` builds kernel + initramfs +
command line (`/etc/kernel/cmdline`) + microcode into one signed EFI file with `ukify`. Use it with
systemd-boot or directly from the firmware; GRUB keeps using the plain kernel.

## Strict mode
`sudo choutes-secureboot strict on` adds `module.sig_enforce=1 lockdown=integrity` to
`/etc/default/grub` (backup kept) and runs `grub-mkconfig`, after a typed yes. Only turn it on
once every module you need is signed (`choutes-secureboot status` lists trusted keys).
`strict off` undoes it.

## Building it yourself with your own key in the kernel
Set `_extra_trusted_cert=/path/to/cert.pem` when running `makepkg`: the certificate is compiled into
the kernel's built-in keyring (`CONFIG_SYSTEM_TRUSTED_KEYS`). Only the public certificate is used.

## What was tested, and how
See `docs/testing.md`. In short: module signature checks (unsigned, wrong key, build key) with and
without enforcement and with lockdown, in QEMU; and a UKI signed with a test key booting under
OVMF with Secure Boot on, while unsigned and wrongly signed images are refused. shim/MokManager,
real firmware and real GPUs were not tested in this environment.
