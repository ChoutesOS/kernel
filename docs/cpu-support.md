# CPU support

Choutes Kernel is built once, for the generic x86-64 baseline (`-march=x86-64 -mtune=generic`,
`CONFIG_GENERIC_CPU=y`, `CONFIG_X86_64_VERSION=1`). It needs a 64-bit x86 CPU and nothing more:
no SSE4.2, AVX, AVX2 or AVX-512 is required to boot.

Newer CPUs are not slowed down to the lowest level everywhere. The kernel detects features at boot
and patches in faster code paths where it has them (alternatives and static calls: crypto with
AES-NI/AVX2/AVX-512, `memcpy`/`memset` with ERMS/FSRM, CRC32, RAID6, page clearing, and so on).
What a generic build gives up is compiler auto-vectorisation of ordinary C code for one CPU level,
which matters little in kernel code.

What is supported is what upstream Linux 7.3 supports on x86_64. This kernel does not claim
support for CPUs upstream dropped, and nothing here was tested on real hardware by the build
(see `docs/benchmarks.md` for how to test).

Checked in this build:
- The compile flags are `-march=x86-64 -mtune=generic` (checked from the real build commands by
  `kernel/scripts/verify-config.sh`).
- It boots in QEMU on the `qemu64` CPU model (x86-64 baseline: no SSE4.2, no AVX), `Nehalem`
  (x86-64-v2), `Haswell-noTSX` (x86-64-v3) and `max` (everything QEMU's software CPU emulates,
  up to AVX2; it has no AVX-512): `kernel/tests/qemu-test.sh`. AVX-512 machines were not tested.

Why not x86-64-v3? The old ChoutesOS "Modern" kernel used v3, which cannot boot on CPUs without
AVX2 (for example many Pentium/Celeron chips up to 2020 and CPUs before Haswell). One kernel for
every computer means v1.
