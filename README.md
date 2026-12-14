# ChoutesOS kernels

## Choutes Kernel (`linux-choutes`) - one kernel for every computer

Choutes Kernel is the single kernel of ChoutesOS: one build, one configuration, for old and new
64-bit x86 processors, tuned for smooth gaming and a smooth desktop. It merges
[linux-cachyos](https://github.com/CachyOS/linux-cachyos) (CachyOS patch topics on Linux 7.3.8),
selected [linux-tkg](https://github.com/Frogging-Family/linux-tkg) patches and
[nvidia-all](https://github.com/Frogging-Family/nvidia-all) NVIDIA packaging. Every item and its
status is in [`integration-manifest/MANIFEST.md`](integration-manifest/MANIFEST.md).

| | |
|---|---|
| Packages | `linux-choutes`, `linux-choutes-headers`, `choutes-kernel-tools`; NVIDIA: `linux-choutes-nvidia-620xx-open-tkg`, `linux-choutes-nvidia-580xx-tkg` |
| Release | `7.3.8-1-choutes` |
| Processors | every x86-64 processor Linux 7.3 supports (`-march=x86-64 -mtune=generic`), with faster code chosen at boot by CPU features ([docs/cpu-support.md](docs/cpu-support.md)) |
| Scheduler | EEVDF with CachyOS tuning + sched_ext ([docs/scheduler.md](docs/scheduler.md)) |
| Gaming and desktop | 1000 Hz, full preemption (dynamic), NTsync, Fsync/futex2, BBRv3, THP, MGLRU, Clang -O3, CachyOS fixes for AMD/Intel/NVIDIA, HDMI, sound, zram |
| Initramfs | gzip, bzip2, lzma, xz, lzo, lz4, zstd ([docs/initramfs.md](docs/initramfs.md)) |
| Secure Boot | signed modules, lockdown, MOK and sbctl, signed UKI ([secure-boot/documentation/secure-boot.md](secure-boot/documentation/secure-boot.md)) |
| Upgrades | the last kernel that booted stays as `linux-choutes-previous` ([docs/upgrades.md](docs/upgrades.md)) |

Build: [docs/building.md](docs/building.md). Tests: [docs/testing.md](docs/testing.md).
GPUs: [docs/gpu-driver-matrix.md](docs/gpu-driver-matrix.md). Benchmarks:
[docs/benchmarks.md](docs/benchmarks.md) (procedure only; no results are published yet).

Layout: `upstream/` (pins), `kernel/` (config, patches, scripts, tests), `nvidia/`, `secure-boot/`,
`packaging/`, `.github/workflows/choutes-kernel*.yml`, `PKGBUILD`.

Licenses: the kernel and all kernel patches are GPL-2.0 (authors kept in each patch); scripts in
this repository are GPL-2.0; NVIDIA drivers keep NVIDIA's license and are not stored here.

---

## Earlier kernels

The earlier linux-tkg builds (`choutesos-modern` for x86-64-v3 and `choutesos-lts` 6.18, packaged as
`linux-choutesproject` and `linux-choutesproject-lts`) are replaced by Choutes Kernel. Their build
files were removed from this branch on 13 December 2026 and stay in the git history (commit
607777d and earlier).

## License

GPL-2.0, like linux-tkg and the Linux kernel. See [LICENSE](LICENSE).
