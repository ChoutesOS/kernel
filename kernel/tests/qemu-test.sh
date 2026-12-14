#!/usr/bin/env bash
# Boots a built Choutes Kernel in QEMU on old and new CPU models with initramfs images in every
# compression mkinitcpio/archiso can make, and checks module signature enforcement.
# Usage: kernel/tests/qemu-test.sh <kernel-build-dir> <work-dir>
#   <kernel-build-dir>: a tree where `make LLVM=1 all` finished (O= dir is fine)
# Needs: qemu-system-x86_64, busybox (static), zstd xz lz4 lzop bzip2 gzip, cpio, openssl.
# Results: <work-dir>/results.txt (one line per boot) and <work-dir>/logs/*.log
set -uo pipefail
here="$(cd "$(dirname "$0")/../.." && pwd)"
B="$(cd "${1:?build dir}" && pwd)"; W="$(mkdir -p "${2:?work dir}" && cd "$2" && pwd)"
mkdir -p "$W/logs"; : > "$W/results.txt"
KREL="$(cat "$B/include/config/kernel.release")"
BZ="$B/arch/x86/boot/bzImage"
ACCEL="tcg"; [ -w /dev/kvm ] && ACCEL="kvm"
export LLVM=1

# 1. Signed in-tree modules (modules_install signs them with the build key) and the test module.
rm -rf "$W/stage" "$W/sigtest"; mkdir -p "$W/stage"
make -s -C "$B" LLVM=1 INSTALL_MOD_PATH="$W/stage" INSTALL_MOD_STRIP=1 DEPMOD=/bin/true modules_install
cp -r "$here/kernel/tests/sigtest" "$W/sigtest"
make -s -C "$B" LLVM=1 M="$W/sigtest" modules
hash="$(sed -n 's/^CONFIG_MODULE_SIG_HASH="\(.*\)"/\1/p' "$B/.config")"
openssl req -new -x509 -newkey rsa:2048 -nodes -days 1 -subj "/CN=untrusted test key/" \
  -keyout "$W/untrusted.key" -out "$W/untrusted.pem" 2>/dev/null
cp "$W/sigtest/choutes_sigtest.ko" "$W/mod-unsigned.ko"
cp "$W/sigtest/choutes_sigtest.ko" "$W/mod-untrusted.ko"
"$B/scripts/sign-file" "$hash" "$W/untrusted.key" "$W/untrusted.pem" "$W/mod-untrusted.ko"
cp "$W/sigtest/choutes_sigtest.ko" "$W/mod-buildkey.ko"
"$B/scripts/sign-file" "$hash" "$B/certs/signing_key.pem" "$B/certs/signing_key.x509" "$W/mod-buildkey.ko"
ntsync="$(find "$W/stage" -name 'ntsync.ko*' | head -n 1)"
case "$ntsync" in *.zst) zstd -qdc "$ntsync" > "$W/ntsync.ko" ;; *.xz) xz -dc "$ntsync" > "$W/ntsync.ko" ;; *) cp "$ntsync" "$W/ntsync.ko" ;; esac

# 2. One initramfs tree.
R="$W/root"; rm -rf "$R"; mkdir -p "$R"/{bin,dev,proc,sys,mods}
cp "$(readlink -f /bin/busybox)" "$R/bin/busybox"
cp "$W"/mod-*.ko "$W/ntsync.ko" "$R/mods/"
cat > "$R/init" <<'INIT'
#!/bin/busybox sh
/bin/busybox --install -s /bin
mount -t proc proc /proc; mount -t sysfs sys /sys; mount -t devtmpfs dev /dev 2>/dev/null
echo "CHOUTES-TEST: booted $(uname -r)"
echo "CHOUTES-TEST: cpu $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2)"
for f in sse4_2 avx avx2 avx512f; do grep -qw $f /proc/cpuinfo && echo "CHOUTES-TEST: cpuflag $f yes" || echo "CHOUTES-TEST: cpuflag $f no"; done
echo "CHOUTES-TEST: sig_enforce $(cat /sys/module/module/parameters/sig_enforce)"
echo "CHOUTES-TEST: sched_ext $(cat /sys/kernel/sched_ext/state 2>/dev/null || echo missing)"
echo "CHOUTES-TEST: preempt $(cat /sys/kernel/debug/sched/preempt 2>/dev/null || dmesg | grep -o 'Dynamic Preempt: [a-z]*' | head -1)"
echo "CHOUTES-TEST: thp $(cat /sys/kernel/mm/transparent_hugepage/enabled)"
echo "CHOUTES-TEST: tcp $(cat /proc/sys/net/ipv4/tcp_congestion_control 2>/dev/null)"
echo "CHOUTES-TEST: vfs_cache_pressure $(cat /proc/sys/vm/vfs_cache_pressure) swappiness $(cat /proc/sys/vm/swappiness)"
echo "CHOUTES-TEST: rt_runtime $(cat /proc/sys/kernel/sched_rt_runtime_us)"
echo "CHOUTES-TEST: hz-check $(grep -m1 -o 'CONFIG_HZ=[0-9]*' /proc/config.gz 2>/dev/null)"
for m in ntsync mod-buildkey mod-untrusted mod-unsigned; do
  if out="$(insmod /mods/$m.ko 2>&1)"; then echo "CHOUTES-TEST: insmod $m ok"; else echo "CHOUTES-TEST: insmod $m refused ($out)"; fi
  rmmod "${m}" 2>/dev/null; rmmod choutes_sigtest 2>/dev/null
done
dmesg | grep -E 'Unpacking initramfs|Initramfs unpacking failed|Loaded X.509 cert|Lockdown|Secure boot|choutes_sigtest|module verification' | sed 's/^/CHOUTES-DMESG: /'
echo "CHOUTES-TEST: done"
poweroff -f
INIT
chmod +x "$R/init"
( cd "$R" && find . -print0 | cpio --null -o -H newc --quiet ) > "$W/initramfs.cpio"

# 3. Every compression (the same options mkinitcpio uses where it matters, e.g. xz --check=crc32).
mkimg() {
  case "$1" in
    zstd)  zstd -q -19 -T0 -f "$W/initramfs.cpio" -o "$W/initramfs.$1" ;;
    xz)    xz -q --check=crc32 -T0 -c "$W/initramfs.cpio" > "$W/initramfs.$1" ;;
    gzip)  gzip -9 -c "$W/initramfs.cpio" > "$W/initramfs.$1" ;;
    lz4)   lz4 -q -l -9 -f "$W/initramfs.cpio" "$W/initramfs.$1" ;;
    lzop)  lzop -q -9 -c "$W/initramfs.cpio" > "$W/initramfs.$1" ;;
    bzip2) bzip2 -9 -c "$W/initramfs.cpio" > "$W/initramfs.$1" ;;
    lzma)  xz -q --format=lzma -c "$W/initramfs.cpio" > "$W/initramfs.$1" ;;
    none)  cp "$W/initramfs.cpio" "$W/initramfs.$1" ;;
  esac
}

boot() {  # name cpu compression extra-cmdline
  local name="$1" cpu="$2" comp="$3" extra="${4:-}" log="$W/logs/$1.log"
  [ -f "$W/initramfs.$comp" ] || mkimg "$comp"
  timeout 600 qemu-system-x86_64 -accel "$ACCEL" -cpu "$cpu" -smp 2 -m 2048 -nographic -no-reboot \
    -kernel "$BZ" -initrd "$W/initramfs.$comp" \
    -append "console=ttyS0 panic=-1 loglevel=6 $extra" > "$log" 2>&1
  if grep -q "CHOUTES-TEST: done" "$log"; then echo "PASS  $name (cpu=$cpu initramfs=$comp $extra)" | tee -a "$W/results.txt"
  else echo "FAIL  $name (cpu=$cpu initramfs=$comp $extra) - see logs/$name.log" | tee -a "$W/results.txt"; fi
}

echo "kernel $KREL, accel $ACCEL" | tee -a "$W/results.txt"
boot cpu-qemu64-zstd   qemu64          zstd
boot cpu-nehalem-xz    Nehalem         xz
boot cpu-haswell-lz4   Haswell-noTSX   lz4
boot cpu-max-gzip      max             gzip
for c in bzip2 lzma lzop none; do boot "initramfs-$c" qemu64 "$c"; done
boot sig-enforce       qemu64          zstd "module.sig_enforce=1"
boot lockdown          qemu64          zstd "module.sig_enforce=1 lockdown=integrity"
grep -h "CHOUTES-TEST: insmod" "$W/logs/sig-enforce.log" "$W/logs/cpu-qemu64-zstd.log" 2>/dev/null | sort | uniq -c
