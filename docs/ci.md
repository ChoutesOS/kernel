# How CI builds the Choutes Kernel

`.github/workflows/choutes-kernel.yml` runs on every push to `main` that touches the kernel.

1. **Patch series and config**: checks the patch checksums, applies the 29 patches to the pinned
   Linux 7.3.8 commit and runs `kernel/scripts/verify-config.sh` on the committed config.
2. **Compile (8 jobs in parallel)**: each job prepares the kernel exactly like the PKGBUILD
   (`makepkg --nobuild`: sources, patches, config) and compiles a part of the source tree with
   ccache (`kernel/scripts/ci-shard.sh`). The jobs only fill compiler caches; nothing is packaged.
3. **Build**: merges the caches, runs the full `makepkg` (almost every object is a cache hit),
   boots the kernel in QEMU, builds the NVIDIA packages, runs the OVMF Secure Boot test and keeps
   the unsigned packages as a workflow artifact for 14 days (`kernel/scripts/ci-inside.sh`).

Why: the free GitHub runner has 4 CPUs and a 6-hour job limit. This config (about 19,000 objects,
6,592 modules, full DWARF debug info for BTF/sched_ext) needed 5 h 40 min just to compile with
ThinLTO in one job, and the job hit the limit at the vmlinux link. Splitting the compile over
parallel jobs keeps every job well under the limit.

Why no LTO: with ThinLTO the long part is the final link of vmlinux and of every module, which a
compiler cache cannot speed up and which cannot be split over jobs. The kernel is built with Clang
-O3 and no LTO. Everything else in the config (generic x86-64, EEVDF + sched_ext, 1000 Hz, full
dynamic preemption, BBRv3, THP, Secure Boot keyrings) is unchanged.

Why the caches match between jobs: every job uses the same container image, the same Arch archive
day (`SNAPSHOT`) and therefore the same Clang, the same paths and the same `SOURCE_DATE_EPOCH`.

Secrets: the kernel's module signing key is made in the build job only and deleted before any
artifact is uploaded. The compile jobs delete the key that `make prepare` makes. A compiler cache
holds compiler output only.

Changing the split: the folder lists are in the `compile` job's matrix. A folder missing from every
list is not an error; the build job then compiles it itself.
