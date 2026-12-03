#!/bin/bash
# Stage 5: QEMU boot verification. Usage: 05-verify-qemu.sh <cycle-number>
set -uo pipefail; cd "$(dirname "$0")/.."; . scripts/config.sh
CYCLE="${1:-1}"; QA="$PWD/qa/cycle-$CYCLE"; mkdir -p "$QA"
ISO="$OUTDIR/$ISO_NAME"; [ -f "$ISO" ] || { echo "ISO missing"; exit 1; }
RAM="${NX_QEMU_RAM:-1024}"
[ "$PROFILE" = lite ] && RAM="${NX_QEMU_RAM:-2048}"
echo "== [5/5] QEMU verify cycle $CYCLE (RAM ${RAM}M, TCG)"
rm -f "$QA/serial.log" "$QA/mon.sock"
qemu-system-x86_64 -name "NX OS verify" -machine pc,accel=tcg -cpu max -m "$RAM" -smp 2 \
  -cdrom "$ISO" -boot d -vga std -display none \
  -serial "file:$QA/serial.log" -monitor "unix:$QA/mon.sock,server,nowait" \
  -pidfile "$QA/qemu.pid" -daemonize
shot() { echo "screendump $QA/$1" | socat - "UNIX-CONNECT:$QA/mon.sock" >/dev/null 2>&1; }
BOOTOK=0
# 90 x 10s = up to 15 min: on throttled shared-CPU hosts a TCG boot of the
# full desktop image can take >400s to reach the getty prompt (observed
# 2026-12-04); the old 40-iteration window produced false BOOT CHECK FAILED
# on healthy boots that were simply still starting lightdm.
for i in $(seq 1 90); do
  sleep 10
  [ "$i" = 3 ] && shot grub-or-boot.ppm
  [ "$i" = 8 ] && shot booting.ppm
  # Real getty prompt is "nx login:" (hostname from casper is shortened in the
  # banner) — the old pattern "nx-os login:" never matched a healthy boot and
  # reported false BOOT CHECK FAILED / was misread as a kernel panic.
  if grep -qE "nx(-os)? login:" "$QA/serial.log" 2>/dev/null; then BOOTOK=1; echo "login prompt reached after ~$((i*10))s"; break; fi
  if grep -qiE "kernel panic|end Kernel panic" "$QA/serial.log" 2>/dev/null; then echo "KERNEL PANIC"; break; fi
done
sleep 5; shot login.ppm
for f in "$QA"/*.ppm; do [ -f "$f" ] && python3 -c "from PIL import Image;import sys;Image.open(sys.argv[1]).save(sys.argv[1][:-4]+'.png')" "$f" && rm -f "$f"; done
echo "quit" | socat - "UNIX-CONNECT:$QA/mon.sock" >/dev/null 2>&1 || kill "$(cat "$QA/qemu.pid" 2>/dev/null)" 2>/dev/null || true
grep -a "NX OS" "$QA/serial.log" | head -3 > "$QA/identity-evidence.txt" || true
if [ "$BOOTOK" = 1 ] && grep -qa "NX OS 1.0" "$QA/serial.log"; then echo "CYCLE $CYCLE: BOOT OK — NX OS identity confirmed on serial console"; exit 0
else echo "CYCLE $CYCLE: BOOT CHECK FAILED (see $QA/serial.log)"; exit 1; fi
