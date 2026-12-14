# Scheduler choice

Choutes Kernel has exactly one CPU scheduler policy built in: **EEVDF** (mainline since 6.6) with the
CachyOS scheduler fixes, plus **sched_ext**, which lets a BPF scheduler from `scx-scheds`
(for example `scx_lavd` or `scx_bpfland`) take over at run time and hand back to EEVDF when it stops.
No second scheduler is compiled in and none can conflict.

Compared:

| | EEVDF + sched_ext (chosen) | BORE |
|---|---|---|
| Source | mainline + CachyOS fixes | out-of-tree patch on EEVDF |
| 7.3 status in CachyOS | their 7.3.8-1 tree runs EEVDF (no BORE code in the tree) | patch kept for their `bore` variant |
| Maintenance | upstream | one maintainer, rebased each release |
| Interactivity tuning | CachyOS base slice 0.4 ms, migration cost 0.4 ms, 1000 Hz, full preemption (changeable with `preempt=`) | burst-based priority |
| Run-time alternative | any sched_ext scheduler, no reboot | none |

BORE often feels good on desktops, but measured differences on 6.x/7.x kernels are small and
workload-dependent. No benchmark was run for this choice (no test hardware here). If measurements
on real hardware (`docs/benchmarks.md`) show BORE clearly better for ChoutesOS users, it can replace
EEVDF in this same single kernel; the two are never shipped together.
