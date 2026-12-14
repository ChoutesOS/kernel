# Benchmark procedure

No benchmark results are published with this kernel yet: none were measured, and none are
invented. This is the procedure to measure on real hardware and compare Choutes Kernel with Arch
`linux`, `linux-tkg` (same tkg pin) and `linux-cachyos` (same CachyOS pin).

## Rules
- Same computer, same ChoutesOS install, same BIOS settings, AC power, fixed CPU governor
  (`powerprofilesctl set performance`), same Mesa/NVIDIA driver, same game build.
- Reboot before each kernel's run; wait 2 minutes idle; close everything else.
- Each test at least 5 runs per kernel; report median and spread (min-max). Alternate kernels
  (A B C D A B C D ...) to cancel drift and heat.
- Record: `uname -r`, `cat /proc/cmdline`, CPU, GPU, RAM, storage, driver versions.

## Tests
| What | Tool | Metric |
|---|---|---|
| Game frame pacing | MangoHud logging (`MANGOHUD_CONFIG=log_duration=120,autostart_log=1`) in 2-3 games with built-in benchmarks (for example Cyberpunk 2077, Shadow of the Tomb Raider, CS2 benchmark map) | average FPS, 1% and 0.1% low, frame time stddev |
| Gaming under load | same, while `stress-ng --cpu $(nproc) --cpu-load 50` and a 4 GB file copy run | 1% low FPS |
| Desktop latency | `schbench -m 2 -t $(nproc) -r 30` | p99 wakeup latency |
| Scheduler latency | `cyclictest -m -p 80 -i 1000 -D 120 -q` with `hackbench` in parallel | max and p99 latency |
| Throughput | `hackbench -g 16 -l 20000`, kernel compile `make -j$(nproc) defconfig all` timed | seconds |
| I/O | `fio --name=randread --rw=randread --bs=4k --iodepth=32 --runtime=60 --time_based` | IOPS, p99 |
| Memory pressure | game + browser with 30 tabs on an 8 GB machine; `psi` (`/proc/pressure/memory`) | stalls, FPS |
| Boot | `systemd-analyze` | kernel + initrd time |
| Power (laptops) | idle 10 min on battery, `upower -d` | W |

## Report
Put raw logs in `benchmarks/<date>-<machine>/`, plus a table with median and spread per kernel.
State plainly where differences are within noise.
