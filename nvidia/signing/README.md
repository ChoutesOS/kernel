# NVIDIA module signing

- **Prebuilt packages (CI):** the kernel build makes a one-time signing key. CI moves it into a
  private temporary folder, `build-nvidia.sh` signs every NVIDIA module with it, checks the signer
  with `modinfo`, and the key is shredded. The key never enters a package, a log or an artifact;
  CI scans the outputs for private keys and fails if it finds one.
- **DKMS on your computer:** `choutes-secureboot mok-setup` makes this computer's MOK and installs
  `/etc/dkms/framework.conf.d/choutes-mok.conf`, so DKMS signs NVIDIA (and other) modules with it.
  Enroll it with `--enroll` for Secure Boot.
- After signing, the NVIDIA initramfs hook rebuilds the initramfs if NVIDIA modules are in
  mkinitcpio's `MODULES=` (early KMS).
