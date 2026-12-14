#!/usr/bin/env bash
# Secure Boot test of a built Choutes Kernel in OVMF (UEFI firmware in QEMU), with test keys only.
# Usage: secure-boot/tests/ovmf-secureboot-test.sh <kernel-build-dir> <initramfs> <work-dir>
#
# Uses the OVMF build that enforces Secure Boot (OVMF_CODE_4M.secboot.fd) with a variable store
# that has test keys enrolled (OVMF_VARS_4M.snakeoil.fd, from Debian/Ubuntu's ovmf package; the
# matching throw-away key is /usr/share/ovmf/PkKek-1-snakeoil.key). No real key is used or made.
#   1. a UKI (kernel + initramfs + command line, systemd-stub) signed with the test db key must boot,
#      and the kernel must report Secure Boot as enabled;
#   2. the same UKI unsigned must be refused by the firmware;
#   3. a UKI signed with a different, unenrolled key must be refused.
set -uo pipefail
B="$(cd "${1:?build dir}" && pwd)"; INITRD="$(readlink -f "${2:?initramfs}")"; W="$(mkdir -p "${3:?work dir}" && cd "$3" && pwd)"
CODE=/usr/share/OVMF/OVMF_CODE_4M.secboot.fd
VARS=/usr/share/OVMF/OVMF_VARS_4M.snakeoil.fd
KEY=/usr/share/ovmf/PkKek-1-snakeoil.key
CERT=/usr/share/ovmf/PkKek-1-snakeoil.pem
STUB=/usr/lib/systemd/boot/efi/linuxx64.efi.stub
for f in "$CODE" "$VARS" "$KEY" "$CERT" "$STUB"; do [ -r "$f" ] || { echo "missing $f"; exit 2; }; done
: > "$W/results.txt"; mkdir -p "$W/logs"
ACCEL=tcg; [ -w /dev/kvm ] && ACCEL=kvm

ukify build --linux "$B/arch/x86/boot/bzImage" --initrd "$INITRD" --stub "$STUB" \
  --cmdline "console=ttyS0 panic=-1 loglevel=7" --uname "$(cat "$B/include/config/kernel.release")" \
  --output "$W/unsigned.efi" >/dev/null || { echo "ukify failed"; exit 2; }
# The packaged snakeoil test key is encrypted with the public passphrase "snakeoil" (Debian's
# README.Debian for ovmf); sbsign cannot ask for it, so decrypt a throw-away copy in the work dir.
( umask 077; openssl pkey -in "$KEY" -passin pass:snakeoil -out "$W/snakeoil.key" ) || { echo "cannot read $KEY"; exit 2; }
sbsign --key "$W/snakeoil.key" --cert "$CERT" --output "$W/signed.efi" "$W/unsigned.efi" >/dev/null 2>&1 \
  || { echo "sbsign failed"; exit 2; }
openssl req -new -x509 -newkey rsa:2048 -nodes -days 1 -subj "/CN=not enrolled/" -keyout "$W/other.key" -out "$W/other.pem" 2>/dev/null
sbsign --key "$W/other.key" --cert "$W/other.pem" --output "$W/wrongkey.efi" "$W/unsigned.efi" 2>/dev/null
sbverify --cert "$CERT" "$W/signed.efi" >/dev/null 2>&1 && echo "sbverify: signed.efi verifies with the test db certificate" | tee -a "$W/results.txt"

run() {  # name efi-file timeout
  local name="$1" efi="$2" t="${3:-900}" esp="$W/esp-$1"
  rm -rf "$esp"; mkdir -p "$esp/EFI/BOOT"; cp "$efi" "$esp/EFI/BOOT/BOOTX64.EFI"
  cp "$VARS" "$W/vars-$name.fd"
  timeout "$t" qemu-system-x86_64 -accel "$ACCEL" -machine q35,smm=on -cpu max -m 2048 -nographic -no-reboot \
    -global driver=cfi.pflash01,property=secure,value=on \
    -drive if=pflash,format=raw,unit=0,readonly=on,file="$CODE" \
    -drive if=pflash,format=raw,unit=1,file="$W/vars-$name.fd" \
    -drive format=raw,file=fat:rw:"$esp" > "$W/logs/$name.log" 2>&1
}

run signed "$W/signed.efi"
if grep -q "CHOUTES-TEST: done" "$W/logs/signed.log" && grep -q "Secure boot enabled" "$W/logs/signed.log"; then
  echo "PASS  signed UKI boots with Secure Boot enabled" | tee -a "$W/results.txt"
else echo "FAIL  signed UKI (see logs/signed.log)" | tee -a "$W/results.txt"; fi
for n in unsigned wrongkey; do
  run "$n" "$W/$n.efi" 180
  if grep -q "CHOUTES-TEST: booted" "$W/logs/$n.log"; then echo "FAIL  $n UKI booted although Secure Boot should refuse it" | tee -a "$W/results.txt"
  elif grep -qiE "Access Denied|Security Violation|verification failed" "$W/logs/$n.log"; then echo "PASS  $n UKI refused by the firmware" | tee -a "$W/results.txt"
  else echo "UNCLEAR $n UKI did not boot, but no refusal message seen (see logs/$n.log)" | tee -a "$W/results.txt"; fi
done
