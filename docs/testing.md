# Test results

## CI build on Arch Linux, 14 December 2026

GitHub Actions run 49278122641 of `.github/workflows/choutes-kernel.yml`, commit 78dc289, in the
`archlinux:base-devel` container on the Arch archive snapshot in `SNAPSHOT`. All steps passed.

| Check | Result |
|---|---|
| 29 patches apply to the pinned Linux 7.3.8 tag (checksums, `apply-patches.sh`) | pass |
| Full `makepkg` of `linux-choutes`, `linux-choutes-headers`, `choutes-kernel-tools` (Clang, no LTO) | pass |
| `verify-config.sh` on the final `.config` and the real compiler flags | pass |
| QEMU boot tests (`kernel/tests/qemu-test.sh`), 10 boots as in the table below | 10 of 10 pass |
| NVIDIA 620.85.02 open modules, built with nvidia-all against this kernel | pass, 5 modules signed with the build key |
| NVIDIA 580.196.11 proprietary modules, with the CachyOS UVM suspend fix as user patch | pass, patch applied, 5 modules signed with the build key |
| No private key in any package or file of the build | pass |
| Secure Boot in OVMF (`secure-boot/tests/ovmf-secureboot-test.sh`), 3 images as below | 3 of 3 pass |

Packages in the artifact `choutes-kernel-unsigned` (unsigned, kept by GitHub for 14 days):
`linux-choutes`, `linux-choutes-headers`, `choutes-kernel-tools`,
`linux-choutes-nvidia-620xx-open-tkg`, `linux-choutes-nvidia-580xx-tkg`, and nvidia-all's
user-space packages for both series (`nvidia-*-utils-tkg`, `lib32-`, `opencl-`, `nvidia-*-settings-tkg`).

## Local test run of 13 December 2026

Kernel `7.3.8-1-choutes`, built with `makepkg` from this repository.
Build machine: Ubuntu 24.04 container (not Arch), Clang/LLD 20.1.2, Rust 1.97.1, bindgen 0.72.1,
pahole 1.30, 4 cores. QEMU 8.2 without KVM (software CPU emulation). No real hardware was used.

### Build
| Check | Result |
|---|---|
| 29 patches apply to Linux 7.3.8 (`apply-patches.sh`, checksums) | pass |
| Patched tree equals CachyOS tag `cachyos-7.3.8-1` + tkg/Choutes patches | pass (no diff) |
| `verify-config.sh` on the final `.config` and the real compiler flags | pass (`-march=x86-64 -mtune=generic`) |
| Kernel and modules build (Clang ThinLTO, local build of 13 Dec; CI builds without LTO since 14 Dec) | pass: bzImage 17 MB, 6,592 modules |
| Packages | `linux-choutes` (161 MB), `linux-choutes-headers` (90 MB), `choutes-kernel-tools` |
| No private key in any package (scan for `PRIVATE KEY`, `*.pem`, `signing_key*`) | pass |

Found and fixed during the run: pahole 1.25 cannot write BTF for this kernel's Rust and Clang 20
debug info ("Error emitting BTF type"); with pahole 1.30 it builds. The PKGBUILD now requires
pahole 1.28 or newer.

### Boot tests in QEMU (`kernel/tests/qemu-test.sh`)
Each boot runs a small initramfs that reports CPU flags and settings and loads modules.

| Boot | CPU model | Initramfs | Result |
|---|---|---|---|
| cpu-qemu64-zstd | qemu64 (baseline x86-64: no SSE4.2, AVX, AVX2) | zstd | pass |
| cpu-nehalem-xz | Nehalem (x86-64-v2) | xz | pass |
| cpu-haswell-lz4 | Haswell-noTSX (x86-64-v3, AVX2) | lz4 | pass |
| cpu-max-gzip | max (QEMU software CPU: up to AVX2, no AVX-512) | gzip | pass |
| initramfs-bzip2 / lzma / lzop / none | qemu64 | bzip2, lzma, lzop, uncompressed | pass (4 of 4) |
| sig-enforce | qemu64, `module.sig_enforce=1` | zstd | pass |
| lockdown | qemu64, `module.sig_enforce=1 lockdown=integrity` | zstd | pass |

Seen in every boot: `Dynamic Preempt: full`, transparent huge pages `always`, TCP `bbr`,
`vfs_cache_pressure` 50, `sched_rt_runtime_us` 980000, the `ntsync` module loads.

Module signatures:
| Module | Enforcement off | `module.sig_enforce=1` | + `lockdown=integrity` |
|---|---|---|---|
| in-tree `ntsync` (signed at install) | loads | loads | loads |
| test module signed with the build key | loads | loads | loads |
| test module signed with an untrusted key | loads | refused ("Key was rejected by service") | refused |
| unsigned test module | loads | refused | refused |

### Secure Boot in OVMF (`secure-boot/tests/ovmf-secureboot-test.sh`)
UEFI firmware with Secure Boot enforced and Debian's published throw-away test keys enrolled.

| Image | Result |
|---|---|
| UKI (kernel + initramfs + command line) signed with the enrolled test key | boots; kernel logs `Secure boot enabled` and loads the db certificate into its platform keyring |
| same UKI, unsigned | refused by the firmware ("Access Denied") |
| same UKI, signed with a key that is not enrolled | refused by the firmware ("Access Denied") |

Found and fixed: the test key file is passphrase-protected, and the "Secure boot enabled" line is
only printed at log level 7; the script now handles both.

### Other checks
- `choutes-kernel-keep`: install, upgrade (old kernel kept only after it booted), second upgrade
  without reboot (last booted kernel kept), restore and removal, in a fake root. Pass.
- `nvidia-detect`: fake sysfs with Turing, Pascal and Kepler cards and a sample
  `supported-gpus.json`. Correct choice for each. The real file's path and format on Arch were not
  checked.
- Shell syntax of every script and the PKGBUILD; YAML of both workflows. Pass.

## Not tested yet
- NVIDIA drivers on a real GPU (they are built and signed in CI, not loaded on hardware).
- Installing with pacman on Arch/ChoutesOS, mkinitcpio, GRUB, snapshots.
- shim, MokManager and the MOK machine keyring; sbctl on real firmware.
- Real hardware of any kind, GPUs, AVX-512 CPUs, laptops.
- Performance: no benchmarks were run (procedure in `docs/benchmarks.md`).
- The kernel.org tarball checksum in the PKGBUILD was copied from kernel.org's signed list, but
  the tarball itself was not downloaded here (the PGP signature check in makepkg guards it).
