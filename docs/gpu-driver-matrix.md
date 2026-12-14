# GPU and driver matrix

`nvidia-detect` reads the GPUs from `/sys/bus/pci/devices` and NVIDIA's own
`supported-gpus.json` (installed by the NVIDIA utils package) to say which package fits. Without
that file it falls back to device ID ranges, which are only a rough guide.

| GPU family | Examples | Driver | Package (Choutes Kernel) |
|---|---|---|---|
| Blackwell, Hopper, Ada, Ampere, Turing | RTX 50/40/30/20, GTX 16 | NVIDIA 620 series, **open** kernel modules | `linux-choutes-nvidia-620xx-open-tkg` + `nvidia-620xx-utils-tkg` |
| Volta, Pascal, Maxwell (2nd and 1st gen) | TITAN V, GTX 10, GTX 9, GTX 750 | NVIDIA 580 series, proprietary modules (last branch for these) | `linux-choutes-nvidia-580xx-tkg` + `nvidia-580xx-utils-tkg` |
| Kepler and older | GTX 600/700 (most), GT 710 | not supported by NVIDIA on 7.x kernels | `nouveau` (in the kernel), Mesa |
| AMD Radeon GCN 1.2 and newer, RDNA | RX 400 to RX 9000 | `amdgpu` (in the kernel) | nothing extra (Mesa) |
| AMD GCN 1.0/1.1 | HD 7000, R9 200 | `amdgpu` with `radeon.si_support=0 amdgpu.si_support=1` (or `cik_`) | nothing extra |
| Intel Gen9 to Xe2 | UHD 620, Iris Xe, Arc A/B | `i915` / `xe` (in the kernel) | nothing extra |

The kernel modules are prebuilt and signed for each kernel release, so no compiler is needed on
the computer. DKMS (`nvidia-dkms`) also works; with Secure Boot, see
`secure-boot/documentation/secure-boot.md`.

Hybrid laptops (Intel/AMD + NVIDIA): both drivers load; PRIME render offload works with
`prime-run` (from `nvidia-prime`). `choutes-nvidia-diag` prints driver, modules, signing and
Wayland settings for bug reports.

Not verified here: none of these combinations ran on real hardware during this build; the table
follows NVIDIA's published support lists and the kernel's own driver support.
