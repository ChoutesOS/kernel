# Unified kernel images
`choutes-secureboot uki [--out FILE]` builds a signed UKI with `ukify` (kernel, initramfs,
`/etc/kernel/cmdline`, microcode). Tested format: `secure-boot/tests/ovmf-secureboot-test.sh`
builds the same kind of UKI and boots it under OVMF with Secure Boot on.
