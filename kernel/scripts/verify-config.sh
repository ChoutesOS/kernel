#!/usr/bin/env bash
# Fails when a Choutes Kernel config breaks a promise of the project.
# Usage: kernel/scripts/verify-config.sh <.config> [build-dir]
#  - one generic x86-64 baseline (no v2/v3/v4, no native, no vendor-only target)
#  - one scheduler (EEVDF + sched_ext; no BORE, BMQ/PDS, MuQSS, RT)
#  - gaming/desktop options, Secure Boot options, every initramfs compression mkinitcpio can make
set -uo pipefail
cfg="${1:?usage: verify-config.sh .config [build-dir]}"; mk="${2:-}"
fail=0
want()  { if grep -qxF -- "$1" "$cfg"; then echo "ok    $1"; else echo "FAIL  $1 (got: $(grep -E "^(# )?${2:-${1%%=*}}[= ]" "$cfg" | head -1))"; fail=1; fi; }
unset_() { if grep -qE "^$1=" "$cfg"; then echo "FAIL  $1 must not be set"; fail=1; else echo "ok    $1 not set"; fi; }
[ -f "$cfg" ] || { echo "FAIL  no config $cfg"; exit 1; }
echo "== CPU baseline"
want "CONFIG_X86_64=y"
want "CONFIG_GENERIC_CPU=y"
want "CONFIG_X86_64_VERSION=1"
unset_ CONFIG_X86_NATIVE_CPU
unset_ CONFIG_MZEN4
for v in MK8 MPSC MCORE2 MATOM MZEN MZEN2 MZEN3 MZEN5 MALDERLAKE MRAPTORLAKE MSAPPHIRERAPIDS; do unset_ "CONFIG_$v"; done
want "CONFIG_IA32_EMULATION=y"
echo "== Scheduler (one policy)"
want "CONFIG_SCHED_CLASS_EXT=y"
for s in SCHED_BORE SCHED_ALT SCHED_BMQ SCHED_PDS SCHED_MUQSS PREEMPT_RT; do unset_ "CONFIG_$s"; done
echo "== Gaming and desktop"
want "CONFIG_CACHY=y"
want "CONFIG_CHOUTES_TUNING=y"
want "CONFIG_PREEMPT=y"
want "CONFIG_PREEMPT_DYNAMIC=y"
want "CONFIG_HZ_1000=y"
want "CONFIG_HZ=1000"
want "CONFIG_NTSYNC=m"
want "CONFIG_LRU_GEN=y"
want "CONFIG_LRU_GEN_ENABLED=y"
want "CONFIG_TCP_CONG_BBR=y"
want 'CONFIG_DEFAULT_TCP_CONG="bbr"'
want "CONFIG_CC_IS_CLANG=y"
want "CONFIG_LTO_NONE=y"   # no LTO: the full build must fit one 6-hour GitHub job (docs/ci.md)
want "CONFIG_RUST=y"
if grep -qE "^CONFIG_ANDROID_BINDER_IPC(_RUST)?=y" "$cfg"; then echo "ok    Android binder (Waydroid)"; else echo "FAIL  no Android binder"; fail=1; fi
ncpus="$(sed -n 's/^CONFIG_NR_CPUS=//p' "$cfg")"
[ -n "$ncpus" ] && [ "$ncpus" -ge 64 ] && echo "ok    CONFIG_NR_CPUS=$ncpus" || { echo "FAIL  CONFIG_NR_CPUS=${ncpus:-missing}"; fail=1; }
want "# CONFIG_CMDLINE_BOOL is not set"
echo "== Initramfs and boot"
for c in GZIP BZIP2 LZMA XZ LZO LZ4 ZSTD; do want "CONFIG_RD_$c=y"; done
want "CONFIG_BLK_DEV_INITRD=y"
want "CONFIG_EFI_STUB=y"
want "CONFIG_KERNEL_ZSTD=y"
want "CONFIG_MODULE_COMPRESS_ZSTD=y"
if grep -qE "^CONFIG_BTRFS_FS=(y|m)$" "$cfg"; then echo "ok    Btrfs (snapshots)"; else echo "FAIL  no Btrfs"; fail=1; fi
echo "== Secure Boot"
want "CONFIG_MODULE_SIG=y"
want "CONFIG_MODULE_SIG_ALL=y"
want 'CONFIG_MODULE_SIG_HASH="sha512"'
want "# CONFIG_MODULE_SIG_FORCE is not set"
want "CONFIG_SECONDARY_TRUSTED_KEYRING=y"
want "CONFIG_SYSTEM_BLACKLIST_KEYRING=y"
want "CONFIG_SYSTEM_EXTRA_CERTIFICATE=y"
want "CONFIG_INTEGRITY_PLATFORM_KEYRING=y"
want "CONFIG_INTEGRITY_MACHINE_KEYRING=y"
want "CONFIG_LOAD_UEFI_KEYS=y"
want "CONFIG_SECURITY_LOCKDOWN_LSM=y"
want "CONFIG_LOCK_DOWN_KERNEL_FORCE_NONE=y"
if grep -q '^CONFIG_MODULE_SIG_KEY="certs/signing_key.pem"$' "$cfg"; then echo "ok    build key made at build time (not a committed key)"; else echo "FAIL  MODULE_SIG_KEY points elsewhere"; fail=1; fi
if [ -n "$mk" ]; then
  echo "== Real compiler flags of the build (from $mk/init/.main.o.cmd)"
  cmd="$mk/init/.main.o.cmd"
  if [ ! -f "$cmd" ]; then echo "FAIL  no $cmd"; fail=1
  else
    if grep -qE -- '-march=(native|x86-64-v[234]|znver|alderlake|skylake)' "$cmd"; then echo "FAIL  CPU-specific -march in the build"; fail=1
    elif grep -q -- '-march=x86-64 -mtune=generic' "$cmd"; then echo "ok    built with -march=x86-64 -mtune=generic"
    else echo "FAIL  generic x86-64 flags not found"; fail=1; fi
  fi
fi
[ "$fail" -eq 0 ] && echo "VERIFIED: config" || echo "NOT VERIFIED: config"
exit "$fail"
