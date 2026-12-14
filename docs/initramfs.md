# Initramfs compression

Choutes Kernel can unpack every initramfs compression that mkinitcpio, dracut and archiso use:
gzip, bzip2, lzma, xz, lzo, lz4 and zstd (`CONFIG_RD_*=y`, all built in), plus an uncompressed
cpio. `verify-config.sh` fails the build if any of them is missing. mkinitcpio's default (zstd)
and archiso's (xz or zstd) both work.

The "Initramfs unpacking failed: invalid magic" error seen with an older ChoutesOS kernel happens
when the kernel lacks the decompressor for the image or the image is damaged; this config has
every decompressor. Each one is booted in QEMU by `kernel/tests/qemu-test.sh` (results in
`docs/testing.md`).
