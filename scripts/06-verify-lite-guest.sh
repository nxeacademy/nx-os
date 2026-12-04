#!/bin/bash
# Lite-only guest check: boot the Lite ISO with an INTERACTIVE serial console,
# log in as the live user and run real commands inside the booted system.
# Evidence -> qa/lite-guest-<cycle>/transcript.log
# Checks: os-release says NX OS, sources.list full noble set, nmap/tcpdump/
# synaptic present, cups NOT preinstalled, metasploit NOT preinstalled,
# free RAM, apt-get update attempt (network in QEMU user-net may be limited;
# the result is recorded honestly either way).
set -uo pipefail; cd "$(dirname "$0")/.."; . scripts/config.sh
CYCLE="${1:-1}"; QA="$PWD/qa/lite-guest-$CYCLE"; mkdir -p "$QA"
ISO="$OUTDIR/$ISO_NAME"; [ -f "$ISO" ] || { echo "ISO missing: $ISO"; exit 1; }
RAM="${NX_QEMU_RAM:-2048}"
SOCK="$QA/serial.sock"; MON="$QA/mon.sock"; rm -f "$SOCK" "$MON" "$QA/transcript.log"
qemu-system-x86_64 -name "NX OS Lite guest check" -machine pc,accel=tcg -cpu max -m "$RAM" -smp 2 \
  -cdrom "$ISO" -boot d -vga std -display none \
  -serial "unix:$SOCK,server,nowait" -monitor "unix:$MON,server,nowait" \
  -pidfile "$QA/qemu.pid" -daemonize
# drive the serial console with expect-style python over the unix socket
python3 - "$SOCK" "$QA/transcript.log" << 'PYEOF'
import socket, sys, time, re
sock_path, log_path = sys.argv[1], sys.argv[2]
log = open(log_path, "ab", buffering=0)
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
for _ in range(50):
    try: s.connect(sock_path); break
    except OSError: time.sleep(1)
s.settimeout(2)
buf = b""
def read_until(pattern, timeout=1500):
    global buf
    end = time.time() + timeout
    while time.time() < end:
        if re.search(pattern, buf): return True
        try:
            data = s.recv(4096)
            if data: buf += data; log.write(data)
        except socket.timeout: pass
    return False
def send(line):
    s.sendall(line.encode() + b"\n"); time.sleep(1)
# Default wait is long: on throttled shared-CPU hosts a TCG boot can take
# >420s to reach the getty prompt (observed 2026-12-04); a short wait made
# this check report false failures on healthy, still-booting images.
ok = read_until(rb"login:")
print("login prompt:", ok)
send("nxos")
read_until(rb"[Pp]assword:", 20)
send("")  # live user: empty password
read_until(rb"\\$ ", 60)
time.sleep(2)
cmds = [
  "cat /etc/os-release",
  "hostname; cat /etc/hostname; cat /etc/casper.conf",
  "systemctl is-enabled lightdm 2>&1; systemctl is-active lightdm 2>&1; ls -la /etc/systemd/system/display-manager.service 2>&1; systemctl get-default",
  "ls /var/log/lightdm/ 2>/dev/null; tail -5 /var/log/Xorg.0.log 2>/dev/null | cat",
  "cat /etc/apt/sources.list",
  "ip -brief addr; ip route; nmcli -t -f STATE,CONNECTIVITY general; nmcli device status | cat",
  "cat /etc/resolv.conf; ls -la /etc/resolv.conf; resolvectl status 2>&1 | head -25",
  "getent hosts archive.ubuntu.com && echo DNS-RESOLUTION-OK || echo DNS-RESOLUTION-FAILED; getent hosts azure.archive.ubuntu.com && echo DNS-AZURE-OK || echo DNS-AZURE-FAILED",
  "resolvectl query archive.ubuntu.com 2>&1 | head -4; timedatectl | grep -i synchronized",
  "sudo apt-get update > /tmp/apt.log 2>&1; echo APT-EXIT:$?; echo APT-FETCH-FAILURES:$(grep -c 'Failed to fetch' /tmp/apt.log); grep -q 'Failed to fetch' /tmp/apt.log && echo APT-RESULT:FAIL || echo APT-RESULT:OK; tail -3 /tmp/apt.log",
  "which nmap tcpdump synaptic gdebi",
  "dpkg -s cups >/dev/null 2>&1 && echo CUPS-PRESENT || echo CUPS-ABSENT-OK; which msfconsole || echo NO-METASPLOIT",
  "systemctl --failed --no-legend | cat; echo FAILED-UNITS-COUNT:$(systemctl --failed --no-legend | wc -l)",
  "systemctl is-active systemd-resolved systemd-timesyncd lightdm | cat",
  "free -m",
  "sudo -n true && echo SUDO-NOPASSWD-OK",
  "ls -la /usr/local/bin/nx-assistant /usr/share/applications/nx-assistant.desktop; python3 -m py_compile /usr/local/bin/nx-assistant && echo ASSISTANT-COMPILE-OK; grep -c nvidia /usr/local/bin/nx-assistant",
  "timeout 180 nx-assistant --self-test 2>&1 | tail -7",
  "systemctl --user is-active pipewire wireplumber pipewire-pulse 2>&1 | cat; systemctl is-active bluetooth fwupd 2>&1 | cat; ls /usr/bin/calamares && echo CALAMARES-PRESENT",
  "sudo /usr/local/bin/nx-driver-check --report 2>/dev/null | head -12",
  "journalctl -p err -b --no-pager 2>/dev/null | head -30; echo JOURNAL-ERR-LINES:$(journalctl -p err -b --no-pager 2>/dev/null | wc -l)",
  "sudo dmesg 2>/dev/null | grep -iE 'firmware.*(fail|missing|not found)' | head -5; echo DMESG-FW-CHECK-DONE",
  "ls /usr/share/applications/ | grep -iE 'synaptic|calamares|nx-'",
  "echo GUEST-CHECK-DONE",
]
for c in cmds:
    send(c)
    wait = 600 if ("apt-get update" in c or "--self-test" in c) else 180
    read_until(rb"GUEST-CHECK-DONE" if c.startswith("echo GUEST") else rb"\\$ ", wait)
print("guest commands done")
PYEOF
echo "screendump $QA/desktop.ppm" | socat - "UNIX-CONNECT:$MON" >/dev/null 2>&1
[ -f "$QA/desktop.ppm" ] && python3 -c "from PIL import Image;import sys;Image.open(sys.argv[1]).save(sys.argv[1][:-4]+'.png')" "$QA/desktop.ppm" && rm -f "$QA/desktop.ppm"
echo "quit" | socat - "UNIX-CONNECT:$MON" >/dev/null 2>&1 || kill "$(cat "$QA/qemu.pid" 2>/dev/null)" 2>/dev/null || true
T="$QA/transcript.log"
FAIL=0
grep -q 'PRETTY_NAME="NX OS 1.0"' "$T" && echo "OK os-release = NX OS" || { echo "FAIL os-release"; FAIL=1; }
grep -q "noble main restricted universe multiverse" "$T" && echo "OK sources.list full noble set" || { echo "FAIL sources.list"; FAIL=1; }
grep -q "/usr/bin/nmap" "$T" && echo "OK nmap present" || { echo "FAIL nmap"; FAIL=1; }
grep -q "NO-METASPLOIT" "$T" && echo "OK metasploit not preinstalled" || { echo "FAIL metasploit check"; FAIL=1; }
grep -q "GUEST-CHECK-DONE" "$T" && echo "OK guest session completed" || { echo "FAIL guest session"; FAIL=1; }
grep -q "/usr/bin/tcpdump" "$T" && echo "OK tcpdump present" || { echo "FAIL tcpdump"; FAIL=1; }
grep -qE "/usr/(s?bin)/synaptic" "$T" && echo "OK synaptic present" || { echo "FAIL synaptic"; FAIL=1; }
grep -q "CUPS-ABSENT-OK" "$T" && echo "OK cups not preinstalled" || { echo "FAIL cups check"; FAIL=1; }
grep -q "FAILED-UNITS-COUNT:0" "$T" && echo "OK zero failed systemd units" || { echo "FAIL failed systemd units present"; FAIL=1; }
grep -q "DNS-RESOLUTION-OK" "$T" && echo "OK DNS resolution works in guest" || { echo "FAIL DNS resolution in guest"; FAIL=1; }
grep -q "APT-RESULT:OK" "$T" && echo "OK apt-get update completed in guest" || { echo "FAIL apt-get update in guest"; FAIL=1; }
grep -q "ASSISTANT-COMPILE-OK" "$T" && echo "OK nx-assistant compiles" || { echo "FAIL nx-assistant compile"; FAIL=1; }
grep -q "SELF-TEST: PASS" "$T" && echo "OK nx-assistant self-test passed in guest" || { echo "FAIL nx-assistant self-test in guest"; FAIL=1; }
grep -q "CALAMARES-PRESENT" "$T" && echo "OK calamares present" || { echo "FAIL calamares missing"; FAIL=1; }
if grep -qa "Failed to start" "$T"; then echo "FAIL boot log contains service start failures"; FAIL=1; else echo "OK no service start failures in boot log"; fi
[ "$FAIL" = 0 ] && echo "LITE GUEST CHECK $CYCLE: PASS" || echo "LITE GUEST CHECK $CYCLE: FAIL (see $T)"
exit $FAIL
