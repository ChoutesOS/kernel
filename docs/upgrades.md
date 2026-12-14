# Installing, upgrading and removing safely

- The package installs `/usr/lib/modules/<release>/vmlinuz`; mkinitcpio's own pacman hook copies it
  to `/boot/vmlinuz-linux-choutes` and builds `/boot/initramfs-linux-choutes.img` (preset
  `linux-choutes`). Nothing touches the boot loader except `grub-mkconfig`, and only when
  `/boot/grub/grub.cfg` already exists (`UPDATE_GRUB` in `/etc/choutes-kernel/keep.conf`).
- **The previous good kernel stays bootable.** Before an upgrade, `choutes-kernel-keep pre` copies
  the installed kernel, its initramfs and its modules aside - but only if that kernel has booted and
  run for two minutes (`choutes-kernel-boot-ok.timer` marks it). After the upgrade it comes back as
  `vmlinuz-linux-choutes-previous` with its modules, so GRUB lists it. If you upgrade twice without
  rebooting, the last kernel that really booted is kept, not the untested one.
- `KEEP_PREVIOUS=no` removes the previous kernel once the new one has run for two minutes.
- Removing `linux-choutes` also removes the previous copy.
- Btrfs: the kernel has Btrfs built in; snapshots made before upgrades (snapper/snap-pac, Timeshift)
  include `/usr/lib/modules`. `/boot` is often a separate FAT partition and is not in a snapshot,
  which is why the previous kernel is kept in `/boot` as well.
- The ChoutesOS LTS kernel (`choutesos-lts`) is not touched or replaced by this package.
- `choutes-kernel-keep status` shows what is kept.
