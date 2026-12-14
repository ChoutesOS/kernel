# NVIDIA packaging

NVIDIA drivers are built with [nvidia-all](https://github.com/Frogging-Family/nvidia-all) at the commit
pinned in `upstream/UPSTREAM.lock`, by `nvidia/scripts/build-nvidia.sh`, against the exact
`linux-choutes` build. They are separate packages, not separate kernel editions:

- `linux-choutes-nvidia-620xx-open-tkg` / `linux-choutes-nvidia-580xx-tkg`: kernel modules for one
  kernel release (they depend on `linux-choutes=<that version>`), signed with the build key.
- `nvidia-620xx-utils-tkg` / `nvidia-580xx-utils-tkg` (and `lib32-`, `opencl-`): the user-space
  driver, as nvidia-all makes it.

Options set for the Choutes build (in the generated `customization.cfg`): `_kerneloverride` to
linux-choutes only, `_dsc_dp_fix=true` for the open modules (replaces CachyOS's DSC patch),
the CachyOS 580 UVM suspend fix from `nvidia/patches/580xx` as an nvidia-all user patch (the other
two CachyOS 580 patches, atomic modeset and KDE hw cursor, are already in nvidia-all's own list),
and stop on any patch error, user patches included. No `-march=native`.

NVIDIA's binaries are downloaded by nvidia-all at build time from NVIDIA and are not stored in
this repository. They remain under NVIDIA's license; built packages carry that license and are
distributed as Arch Linux and other distributions do (NVIDIA allows redistribution of the
unmodified driver package).
