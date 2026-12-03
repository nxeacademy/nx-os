#!/bin/bash
# Stage 5: QEMU boot verification. Usage: 05-verify-qemu.sh <cycle-number>
set -uo pipefail; cd "$(dirname "$0")/.."; . scripts/config.sh
CYCLE="${1:-1}"; QA="$PWD/qa/cycle-$CYCLE"; mkdir -p "$QA"
ISO="$OUTDIR/$ISO_NAME"; [ -f "$ISO" ] || { echo "ISO missing"; exit 1; }
RAM="${NX_QEMU_RAM:-1024}"
[ "$PROFILE" = lite ] && RAM="${NX_QEMU_RAM:-2048}"
echo "== [5/5] QEMU verify cycle $CYCLE (RAM ${RAM}M, TCG)"
rm -f "$QA/serial.log" "$QA/mon.sock" "$QA/serial.sock"
# Serial over a unix socket (same backend as 06-verify-lite-guest.sh, which
# reliably gets a getty): with the "file:" chardev, dev-ttyS0.device timed
# out under TCG CPU throttling and serial-getty's dependency failed, so no
# login prompt ever appeared even though the desktop booted fine (verified
# via the login screenshot, cycle-5). A passive logger copies the socket
# stream to serial.log for the checks below.
qemu-system-x86_64 -name "NX OS verify" -machine pc,accel=tcg -cpu max -m "$RAM" -smp 2 \
  -cdrom "$ISO" -boot d -vga std -display none \
  -serial "unix:$QA/serial.sock,server,nowait" -monitor "unix:$QA/mon.sock,server,nowait" \
  -pidfile "$QA/qemu.pid" -daemonize
python3 - "$QA/serial.sock" "$QA/serial.log" << 'PYEOF' &
import socket, sys
sock_path, log_path = sys.argv[1], sys.argv[2]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
import time
for _ in range(100):
    try: s.connect(sock_path); break
    except OSError: time.sleep(0.5)
s.settimeout(5)
with open(log_path, "ab", buffering=0) as log:
    while True:
        try:
            d = s.recv(4096)
            if not d: break
            log.write(d)
        except socket.timeout: pass
        except OSError: break
PYEOF
LOGGER_PID=$!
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
  # Getty prompt is "<hostname> login:". Hostname is "nx-os" once the casper
  # FLAVOUR fix is in (older broken images renamed it to "nx" from
  # .disk/info). Accept both so this script can also diagnose old images;
  # the old pattern required exactly "nx-os login:" while the broken image
  # printed "nx login:", producing false BOOT CHECK FAILED reports.
  if grep -qE "nx(-os)? login:" "$QA/serial.log" 2>/dev/null; then BOOTOK=1; echo "login prompt reached after ~$((i*10))s"; break; fi
  if grep -qiE "kernel panic|end Kernel panic" "$QA/serial.log" 2>/dev/null; then echo "KERNEL PANIC"; break; fi
done
sleep 5; shot login.ppm
for f in "$QA"/*.ppm; do [ -f "$f" ] && python3 -c "from PIL import Image;import sys;Image.open(sys.argv[1]).save(sys.argv[1][:-4]+'.png')" "$f" && rm -f "$f"; done
echo "quit" | socat - "UNIX-CONNECT:$QA/mon.sock" >/dev/null 2>&1 || kill "$(cat "$QA/qemu.pid" 2>/dev/null)" 2>/dev/null || true
sleep 2; kill "$LOGGER_PID" 2>/dev/null || true
grep -a "NX OS" "$QA/serial.log" | head -3 > "$QA/identity-evidence.txt" || true
if [ "$BOOTOK" = 1 ] && grep -qa "NX OS 1.0" "$QA/serial.log"; then echo "CYCLE $CYCLE: BOOT OK — NX OS identity confirmed on serial console"; exit 0
else echo "CYCLE $CYCLE: BOOT CHECK FAILED (see $QA/serial.log)"; exit 1; fi
