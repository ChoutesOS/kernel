# Choutes Kernel integration manifest (linux-choutes 7.3.8-2)

Every component of linux-tkg, linux-cachyos and nvidia-all that applies to Linux 7.3, with what
Choutes Kernel did with it. Pins are in `upstream/UPSTREAM.lock`. Status words:

- **Integrated**: taken as is (patch file in `kernel/patches/7.3/`, original author kept).
- **Adapted**: taken and changed for Choutes (what changed is written next to it).
- **Merged**: the same change comes from two sources; one copy is kept.
- **Superseded**: another kept component already does it (named next to it).
- **Incompatible**: cannot be combined with a kept component.
- **Excluded**: left out on purpose (reason next to it).

Base: Linux stable **v7.3.8** (`5c986616994475d0e5f56f22dfddd2fadcd2c07b`, GPL-2.0-only).

## 1. CachyOS kernel (CachyOS/linux tag `cachyos-7.3.8-1`, `6cbeb8c5e34e…`)

CachyOS now publishes its 7.3 kernel as a patched tree. Choutes splits `v7.3.8..cachyos-7.3.8-1`
by topic branch into separate patches, so each topic can be reviewed and refreshed on its own.
Applied together they give exactly the CachyOS tree (checked: `git diff cachyos-7.3.8-1` after
applying 1010-1100 shows only CachyOS's own `tag-release.sh`, which is not kernel code).

| Patch | Topic branch (head) | Status | Notes |
|---|---|---|---|
| 1010-cachyos-cachy | 7.3/cachy (97a8b197) | Integrated | `CONFIG_CACHY` desktop tuning, ADIOS I/O scheduler, O3 option, x86-64 levels in Kconfig, AMD P-State and other fixes |
| 1020-cachyos-sched | 7.3/sched (1d1df753) | Integrated | EEVDF/sched_ext fixes; no second scheduler |
| 1030-cachyos-bbr3 | 7.3/bbr3 (a52f724c) | Integrated | BBRv3 replaces BBRv1 in `tcp_bbr`; BBR is the default |
| 1040-cachyos-fixes | 7.3/fixes (b5c53f72) | Integrated | backported fixes |
| 1050-cachyos-hdmi | 7.3/hdmi (610d8a3d) | Integrated | HDMI fixes |
| 1060-cachyos-zram | 7.3/zram (945fb569) | Integrated | zram improvements |
| 1070-cachyos-amd-iommu | 7.3/amd-iommu (cf18d488) | Integrated | |
| 1080-cachyos-vesa-dsc-bpp | 7.3/vesa-dsc-bpp (cd17013d) | Integrated | DSC bits-per-pixel fix |
| 1090-cachyos-snd-codecs | 7.3/snd-codecs (eec9fb47) | Integrated | audio codec support |
| 1100-cachyos-t2 | 7.3/t2 (b5b0300c) | Integrated | Apple T2 Macs (incl. `drivers/mfd/macsmc.c`) |
| 1200-cachyos-misc-dkms-clang | kernel-patches `misc/dkms-clang.patch` | Integrated | lets DKMS modules build with Clang against an LTO kernel |
| BORE (`sched/0001-bore-cachy.patch`) | kernel-patches | Excluded | one scheduler policy: EEVDF + sched_ext. Note: CachyOS's PKGBUILD still runs `scripts/config -e SCHED_BORE` for its default `cachyos` scheduler, but the 7.3.8-1 tree has no BORE code and that PKGBUILD does not add the BORE patch for `cachyos`, so Kconfig drops the symbol: CachyOS's own default 7.3.8 kernel runs EEVDF too |
| BMQ/PDS (`sched/0001-prjc-cachy.patch`) | kernel-patches | Incompatible | replaces the scheduler |
| RT (`misc/0001-rt-i915.patch`, PREEMPT_RT) | kernel-patches | Excluded | real-time trades throughput and latency under load for determinism; not a desktop/gaming default |
| hardened (`misc/0001-hardened.patch`) | kernel-patches | Excluded | conflicts with performance options; a different product |
| aufs | kernel-patches | Excluded | not used by ChoutesOS (archiso uses overlayfs) |
| r8125 | kernel-patches / PKGBUILD | Excluded | mainline `r8169` drives RTL8125 |
| handheld (`misc/0001-handheld.patch`, 181 files) | kernel-patches | Excluded (candidate) | applies cleanly to this tree (dry run: offsets only). CachyOS ships it only in its separate handheld (deckify) kernel. It would go into this same single kernel once tested on handheld hardware; not tested here |
| acpi-call (`misc/0001-acpi-call.patch`) | kernel-patches | Excluded (candidate) | deckify only in CachyOS; lets root call any ACPI method, which is a lockdown bypass; needs a decision |
| CachyOS NVIDIA open patches (DSC tables, Bigscreen Beyond) | kernel-patches `misc/nvidia` | Superseded | nvidia-all `_dsc_dp_fix=true` applies the same fixes for 595+ |
| CachyOS NVIDIA 580xx patches (atomic modeset default, KDE hw cursor, UVM suspend guard) | kernel-patches `misc/nvidia-580xx` | Adapted | the atomic-modeset and KDE hw-cursor patches are byte-identical to ones nvidia-all already applies to the closed 580 modules, so only the UVM suspend guard is a Choutes user patch (`nvidia/patches/580xx`); the build fails if it does not apply cleanly |
| PKGBUILD option: generic x86-64 level (`GENERIC_V1`) | linux-cachyos | Integrated | `GENERIC_CPU=y`, `X86_64_VERSION=1` |
| PKGBUILD: native CPU forced when building 580xx | linux-cachyos | Excluded | breaks the generic baseline; the 580xx modules build fine against generic headers |
| PKGBUILD: O3, 1000 Hz, full preempt, tickless full, THP always, BBR | linux-cachyos | Integrated | same values in `kernel/config/choutes.config` |
| PKGBUILD: ThinLTO | linux-cachyos | Left out | a ThinLTO build of this config takes longer than GitHub's 6-hour job limit on the free runner; the kernel is built without LTO (docs/ci.md) |
| PKGBUILD: AutoFDO / Propeller | linux-cachyos | Excluded | needs per-machine profiles; not reproducible in public CI |
| CachyOS config symbols not in this tree (`SCHED_POC_SELECTOR`, `MIN_BASE_SLICE_NS`, `SENSORS_APPLESMC_T2`, `SATA_INIC162X`) | linux-cachyos `config` | Superseded | Kconfig drops them in CachyOS's build too |

## 2. linux-tkg (Frogging-Family/linux-tkg `7b11db224977…`; patches imported at `52d90603103a…`, unchanged since)

| Item | Status | Notes |
|---|---|---|
| PKGBUILD: `vdso_install` with the LLVM flags (tkg 7b11db2) | Integrated | headers package installs the vDSO with the same Clang/LLVM settings as the build |
| clear-patches #1 PCI PME wakeups timeout | Integrated (2010) | Arjan van de Ven |
| clear-patches #2 TCP memory tuning | Integrated (2020) | |
| clear-patches #3 rwsem spin faster | Excluded | busy spinning without `cpu_relax()`: power and SMT cost |
| clear-patches #4 initialize ATA before graphics | Integrated (2030) | |
| clear-patches #5 accept() in LIFO order | Integrated (2040) | |
| glitched-base #1 banner | Adapted (2050 → 3010) | says "CHOUTES" |
| glitched-base #2 vfs_cache_pressure 50, sched_rt_runtime 0.98 s | Adapted (2060 → 3010) | behind `CONFIG_CHOUTES_TUNING` |
| glitched-base #3, #15 setlocalversion | Integrated (2070, 2120) | |
| glitched-base #4 Zenify Kconfig | Superseded | `CONFIG_CACHY` + `CONFIG_CHOUTES_TUNING` |
| glitched-base #5 TCP YeAH selectable | Integrated (2080) | |
| glitched-base #6 THP defrag | Superseded | identical in `CONFIG_CACHY` |
| glitched-base #7 cake default selectable | Integrated (2090) | |
| glitched-base #8 max_map_count INT_MAX-5 | Integrated (2100) | games with many mappings (Proton) |
| glitched-base #9 swap readahead 0 | Superseded | CachyOS sets `page_cluster=0` |
| glitched-base #10 default elevator | Superseded | CachyOS elevator choice + ADIOS |
| glitched-base #11, #14 | Merged | already in CachyOS |
| glitched-base #12 schedutil not forced | Integrated (2110) | |
| glitched-base #13 intel_pstate enable | Merged | already in CachyOS |
| glitched-base #16 dm-crypt no workqueues | Adapted (2130 → 3010) | behind `CONFIG_CHOUTES_TUNING` |
| glitched-base #17 split-lock mitigation off | Superseded | `CONFIG_CACHY` |
| glitched-base #18 `__always_inline` | Merged | in mainline |
| glitched-eevdf base_slice / migration cost / nr_migrate | Superseded | CachyOS values (0.4 ms, 0.4 ms, 8) |
| glitched-eevdf CFS bandwidth slice 3 ms | Adapted (3010) | behind `CONFIG_CHOUTES_TUNING` |
| glitched-eevdf energy_aware=0 | Excluded | hurts EAS on laptops and hybrid CPUs |
| glitched-eevdf dirty ratio 20/50 | Excluded | long writeback stalls on slow disks; a sysctl if wanted |
| misc-additions #1 Magic Trackpad 2 | Integrated (2140) | |
| misc-additions #2 old governors revert | Integrated (2150) | |
| misc-additions #3 ASLR bits maximum | Integrated (2160) | |
| misc-additions #4 AMD private color | Merged | in CachyOS |
| misc-additions #5 amdgpu min power limit override | Adapted (2170) | refreshed for 7.3 (fuzz), diff checked |
| misc-additions #6, #7 | Merged | already present |
| O3 patch | Superseded | CachyOS O3 option |
| ntsync / fsync / futex2 patches | Superseded | in mainline 7.3 (`CONFIG_NTSYNC=m`) |
| ACS override | Excluded | breaks IOMMU isolation |
| userns CLONE_NEWUSER sysctl | Excluded | Arch dropped it; breaks sandboxes (Flatpak, browsers) |
| OpenRGB SMBus | Excluded | board-specific risk |
| clang Polly | Excluded | experimental |
| MuQSS, BMQ/PDS (Project C), BORE, CFS glitched | Incompatible | one scheduler |
| SUSE ksym-provides, Fedora RPM, Gentoo kconfig and print-firmware | Excluded | other distributions' tooling |

## 3. nvidia-all (Frogging-Family/nvidia-all `00d888d1809f…`)

| Feature | Status | How |
|---|---|---|
| Branch and version selection | Adapted | `nvidia/versions.conf` pins 620.85.02 (open) and 580.196.11 (closed) instead of "newest" |
| Open vs proprietary modules by GPU generation | Integrated | `_open_source_modules`; `nvidia-detect` picks per GPU (supported-gpus.json `kernelopen`/`legacybranch`, ID ranges as fallback) |
| Kernel override (build for this kernel) | Integrated | `_kerneloverride=linux-choutes`, module package depends on the exact kernel release |
| Module signing | Integrated | `_module_signing=true` with this build's throw-away key; checked with `modinfo -F signer` |
| DKMS | Integrated | `_dkms` available; on ChoutesOS DKMS signs with the computer's MOK (`nvidia/dkms/choutes-mok.conf`) |
| Compression, pacman hooks, initramfs | Integrated | nvidia-all packaging; plus `90-choutes-nvidia-initramfs.hook` for early KMS |
| Diagnostics | Adapted | `choutes-nvidia-diag` |
| User patches | Integrated | CachyOS 580xx fixes |
| DSC/DP fixes | Integrated | `_dsc_dp_fix=true` for the open series |
| Legacy branches (470 and older) | Excluded | not supported by NVIDIA on current kernels; nouveau |
| Licensing | Respected | NVIDIA files are downloaded from NVIDIA at build time and never stored in this repository |

## 4. Choutes additions

| Item | Status | Notes |
|---|---|---|
| 3010 `CONFIG_CHOUTES_TUNING` | New | one switch for the kept linux-tkg tweaks |
| `kernel/config/choutes.config` | New | generic x86-64 v1, EEVDF + sched_ext, 1000 Hz, Clang -O3 without LTO, Secure Boot keyrings, all initramfs compressions |
| `choutes-kernel-keep` | New | previous good kernel stays bootable until the new one has run |
| `choutes-secureboot` | New | MOK / sbctl signing, UKI, strict mode |
