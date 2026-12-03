#!/bin/bash
# Stage 1 (Lite): debootstrap an Ubuntu 24.04 rootfs and install the Lite packages.
# Lite = slim base (kernel/casper/plymouth/grub) + packages-lite.txt (XFCE/LightDM,
# nmap/tcpdump, synaptic/software-properties-gtk/gdebi, calamares) +
# packages-drivers-lite.txt (driver auto-detect stack WITHOUT cups/gutenprint).
# Runs in its own rootfs (NX_ROOTFS, default /var/nx-os-build/rootfs-lite) and
# never touches the slim/full rootfs. Usage: sudo ./scripts/01-build-rootfs-lite.sh
set -euo pipefail; cd "$(dirname "$0")/.."
export PROFILE=lite
export NX_ROOTFS="${NX_ROOTFS:-/var/nx-os-build/rootfs-lite}"
. scripts/config.sh
[ "$(id -u)" = 0 ] || { echo "must run as root"; exit 1; }
echo "== [1/5] rootfs (lite) -> $ROOTFS"
mkdir -p "$ROOTFS"
if [ -f "$ROOTFS/.nx-debootstrap-done" ]; then echo "resuming: debootstrap base already present"; else
rm -rf "$ROOTFS"; mkdir -p "$ROOTFS"
debootstrap --arch="$ARCH" --components=main,restricted,universe,multiverse "$UBUNTU_SUITE" "$ROOTFS" "$UBUNTU_MIRROR"
touch "$ROOTFS/.nx-debootstrap-done"; fi
cat > "$ROOTFS/etc/apt/sources.list" << S
deb $UBUNTU_MIRROR $UBUNTU_SUITE main restricted universe multiverse
deb $UBUNTU_MIRROR $UBUNTU_SUITE-updates main restricted universe multiverse
deb $UBUNTU_MIRROR $UBUNTU_SUITE-security main restricted universe multiverse
S
printf '127.0.0.1 localhost %s\n::1 localhost ip6-localhost\n' "$LIVE_HOST" > "$ROOTFS/etc/hosts"
# Build-VM networking only: reuse the host's apt proxy + DNS inside the chroot (removed before imaging).
# CRITICAL: the proxy hostname must resolve inside the chroot to the SAME address as on the
# host (/etc/hosts entry) — DNS alone returns a dead address and every apt fetch fails.
grep -E 'hatch-egress-proxy' /etc/hosts >> "$ROOTFS/etc/hosts" 2>/dev/null || true
cp /etc/resolv.conf "$ROOTFS/etc/resolv.conf" 2>/dev/null || true
mount -t proc proc "$ROOTFS/proc" 2>/dev/null || true; mount -t sysfs sys "$ROOTFS/sys" 2>/dev/null || true; mount --bind /dev "$ROOTFS/dev" 2>/dev/null || true; mount -t devpts devpts "$ROOTFS/dev/pts" 2>/dev/null || true
cleanup() { umount -lf "$ROOTFS/dev/pts" "$ROOTFS/dev" "$ROOTFS/sys" "$ROOTFS/proc" 2>/dev/null || true; }
trap cleanup EXIT
BASE=$(grep -vE '^\s*(#|$)' scripts/packages-slim.txt)
EXTRA=$(grep -vE '^\s*(#|$)' scripts/packages-lite.txt)
PKGS=$(grep -vE '^\s*(#|$)' scripts/packages-drivers-lite.txt)
chroot "$ROOTFS" /usr/bin/env DEBIAN_FRONTEND=noninteractive LANG=C http_proxy="$http_proxy" https_proxy="$https_proxy" HTTP_PROXY="$HTTP_PROXY" HTTPS_PROXY="$HTTPS_PROXY" apt-get update -qq -o Acquire::Retries=8 -o Acquire::http::Pipeline-Depth=0
ok=0
for attempt in 1 2 3 4 5; do
  if chroot "$ROOTFS" /usr/bin/env DEBIAN_FRONTEND=noninteractive LANG=C http_proxy="$http_proxy" https_proxy="$https_proxy" HTTP_PROXY="$HTTP_PROXY" HTTPS_PROXY="$HTTPS_PROXY" apt-get install -y --fix-missing -o Acquire::Retries=8 -o Acquire::http::Pipeline-Depth=0 -o Acquire::http::Timeout=60 --no-install-recommends $BASE $EXTRA $PKGS; then ok=1; break; fi
  echo "apt install attempt $attempt failed (transient mirror/proxy errors are common) — retrying"
  sleep 8; chroot "$ROOTFS" /usr/bin/env DEBIAN_FRONTEND=noninteractive LANG=C http_proxy="$http_proxy" https_proxy="$https_proxy" HTTP_PROXY="$HTTP_PROXY" HTTPS_PROXY="$HTTPS_PROXY" apt-get update -qq -o Acquire::Retries=8 -o Acquire::http::Pipeline-Depth=0 || true
done
[ "$ok" = 1 ] || { echo "apt install failed after 5 attempts"; exit 1; }
chroot "$ROOTFS" locale-gen en_US.UTF-8 >/dev/null 2>&1 || true
# Casper live user/host
sed -i "s/^export USERNAME=.*/export USERNAME=\"$LIVE_USER\"/; s/^export HOST=.*/export HOST=\"$LIVE_HOST\"/" "$ROOTFS/etc/casper.conf" 2>/dev/null || true
# CRITICAL (verified bug, 2026-12-04): casper overrides USERNAME and HOST from
# the first word of /cdrom/.disk/info ("NX" -> user/host "nx") unless FLAVOUR
# is already set in casper.conf. That silently renamed the live user to "nx",
# so serial login as nxos failed and the getty prompt read "nx login:".
# Setting FLAVOUR here is casper's own documented skip mechanism.
grep -q '^export FLAVOUR=' "$ROOTFS/etc/casper.conf" 2>/dev/null || echo "export FLAVOUR=\"$LIVE_USER\"" >> "$ROOTFS/etc/casper.conf"
# Initramfs must include casper + plymouth: regenerate for the installed kernel
KV=$(ls "$ROOTFS/boot" | grep -oE 'vmlinuz-.*' | head -1 | sed 's/vmlinuz-//')
echo "kernel: $KV"
chroot "$ROOTFS" update-initramfs -u -k "$KV"
# strip build-VM-only networking again — the shipped system must not inherit this VM's proxy
printf '127.0.0.1 localhost %s\n::1 localhost ip6-localhost\n' "$LIVE_HOST" > "$ROOTFS/etc/hosts"
rm -f "$ROOTFS/etc/apt/apt.conf.d/80hatch-egress-proxy"
ln -sf /run/systemd/resolve/stub-resolv.conf "$ROOTFS/etc/resolv.conf" 2>/dev/null || true
chroot "$ROOTFS" apt-get clean
rm -rf "$ROOTFS/var/lib/apt/lists/"* "$ROOTFS/tmp/"* "$ROOTFS/var/tmp/"*
mkdir -p output
chroot "$ROOTFS" dpkg-query -W --showformat='${Package} ${Version}\n' > output/rootfs-manifest-lite.txt 2>/dev/null || true
du -sh "$ROOTFS"; echo "== rootfs (lite) done"
