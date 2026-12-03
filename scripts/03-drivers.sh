#!/bin/bash
# Stage 3: verify the driver stack actually landed in the rootfs (fails the build if not).
set -euo pipefail; cd "$(dirname "$0")/.."; . scripts/config.sh
echo "== [3/5] driver stack verification"
FAIL=0
DRIVERLIST="scripts/packages-drivers.txt"
[ "$PROFILE" = lite ] && DRIVERLIST="scripts/packages-drivers-lite.txt"
while read -r pkg; do
  [ -z "$pkg" ] && continue
  if chroot "$ROOTFS" dpkg -s "$pkg" >/dev/null 2>&1; then echo "  OK   $pkg"; else echo "  MISS $pkg"; FAIL=1; fi
done < <(grep -vE '^\s*(#|$)' "$DRIVERLIST")
if [ "$PROFILE" = lite ]; then
  # Lite rule: printer stack must NOT be preinstalled (on-demand via NX Driver Check)
  for pkg in cups printer-driver-gutenprint; do
    if chroot "$ROOTFS" dpkg -s "$pkg" >/dev/null 2>&1; then echo "  FAIL $pkg preinstalled in Lite (must be on-demand)"; FAIL=1; else echo "  OK   $pkg absent (on-demand, Lite)"; fi
  done
  # Lite rule: Boss's exact package orders
  for pkg in nmap tcpdump synaptic software-properties-gtk gdebi lightdm xfce4 calamares; do
    if chroot "$ROOTFS" dpkg -s "$pkg" >/dev/null 2>&1; then echo "  OK   $pkg (lite)"; else echo "  MISS $pkg (lite)"; FAIL=1; fi
  done
  if chroot "$ROOTFS" dpkg -s metasploit-framework >/dev/null 2>&1; then echo "  FAIL metasploit-framework preinstalled in Lite (must be optional)"; FAIL=1; else echo "  OK   metasploit-framework absent (optional, Lite)"; fi
fi
[ -x "$ROOTFS/usr/local/bin/nx-driver-check" ] && echo "  OK   nx-driver-check installed" || { echo "  MISS nx-driver-check"; FAIL=1; }
[ "$FAIL" = 0 ] || { echo "driver verification FAILED"; exit 1; }
echo "== drivers verified"
