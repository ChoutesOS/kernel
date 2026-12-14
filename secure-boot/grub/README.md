# GRUB
This repository does not install or change GRUB. `grub-mkconfig` lists `vmlinuz-linux-choutes` and
`vmlinuz-linux-choutes-previous` by itself. With shim, GRUB must be the copy that shim starts
(`grubx64.efi`, signed for your MOK or built with `shim_lock`). `choutes-secureboot strict on|off`
edits only `GRUB_CMDLINE_LINUX_DEFAULT` in `/etc/default/grub` (with a backup) after a typed yes.
