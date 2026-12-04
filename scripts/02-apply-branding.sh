#!/bin/bash
# Stage 2: apply the NX branding + theme + driver-check pack into the rootfs.
set -euo pipefail; cd "$(dirname "$0")/.."; . scripts/config.sh
echo "== [2/5] branding -> $ROOTFS"
cp -a branding/overlay/. "$ROOTFS/"
# Lite profile: XFCE/LightDM layer on top of the shared NX pack (slim/full untouched)
if [ "$PROFILE" = lite ]; then
  cp -a branding/overlay-lite/. "$ROOTFS/"
  chmod +x "$ROOTFS/usr/local/bin/nx-driver-check" "$ROOTFS/usr/local/bin/nx-welcome" "$ROOTFS/usr/local/bin/nx-install-metasploit" "$ROOTFS/usr/local/bin/nx-assistant" 2>/dev/null || true
  # Calamares: use the NX branding component instead of the Ubuntu one
  if [ -f "$ROOTFS/etc/calamares/settings.conf" ]; then
    sed -i 's|^branding:.*|branding: nx|' "$ROOTFS/etc/calamares/settings.conf"
    grep -q '^branding: nx' "$ROOTFS/etc/calamares/settings.conf" || echo "WARN: calamares branding switch failed"
  fi
  # LightDM is the display manager in Lite
  mkdir -p "$ROOTFS/etc/X11"
  echo "/usr/sbin/lightdm" > "$ROOTFS/etc/X11/default-display-manager"
  echo "lite layer applied (XFCE/LightDM/Calamares-NX)"
fi
# Network fix guard (v1.1, root cause in overlay-lite/etc/netplan/):
# without a netplan renderer file, netplan.io's 10-globally-managed-devices
# leaves wired ethernet UNMANAGED in NetworkManager -> no DHCP -> no DNS.
# The overlay ships 01-network-manager-all.yaml; enforce it here too so a
# recovered/rebuilt rootfs can never silently lose it again.
if [ "$PROFILE" = lite ]; then
  mkdir -p "$ROOTFS/etc/netplan"
  if [ ! -f "$ROOTFS/etc/netplan/01-network-manager-all.yaml" ]; then
    printf '# Let NetworkManager manage all devices on this system\nnetwork:\n  version: 2\n  renderer: NetworkManager\n' > "$ROOTFS/etc/netplan/01-network-manager-all.yaml"
    echo "netplan NM renderer file restored by stage-02 guard"
  fi
  chmod 600 "$ROOTFS/etc/netplan/01-network-manager-all.yaml" 2>/dev/null || true
fi
# Casper FLAVOUR guard (see 01-build-rootfs-lite.sh): without FLAVOUR set,
# casper renames the live user/host from .disk/info's first word ("NX").
if [ -f "$ROOTFS/etc/casper.conf" ]; then
  grep -q '^export FLAVOUR=' "$ROOTFS/etc/casper.conf" || echo "export FLAVOUR=\"$LIVE_USER\"" >> "$ROOTFS/etc/casper.conf"
fi
# assets into place
mkdir -p "$ROOTFS/usr/share/backgrounds/nx" "$ROOTFS/usr/share/pixmaps" "$ROOTFS/usr/share/plymouth/themes/nx" "$ROOTFS/boot/grub/themes/nx"
cp assets/nx-wallpaper.png assets/nx-wallpaper-lock.png assets/nx-wallpaper-1280.png "$ROOTFS/usr/share/backgrounds/nx/"
cp assets/nx-logo.png "$ROOTFS/usr/share/pixmaps/nx-logo.png"
cp assets/nx-logo.png "$ROOTFS/usr/share/plymouth/themes/nx/logo.png"
cp assets/nx-grub-bg.png "$ROOTFS/boot/grub/themes/nx/background.png"
# GRUB defaults for installed systems
if [ -f "$ROOTFS/etc/default/grub" ]; then
  sed -i 's|^GRUB_DISTRIBUTOR=.*|GRUB_DISTRIBUTOR="NX OS"|' "$ROOTFS/etc/default/grub"
  grep -q '^GRUB_THEME=' "$ROOTFS/etc/default/grub" || echo 'GRUB_THEME="/boot/grub/themes/nx/theme.txt"' >> "$ROOTFS/etc/default/grub"
  sed -i 's|^GRUB_TIMEOUT_STYLE=.*|GRUB_TIMEOUT_STYLE=menu|' "$ROOTFS/etc/default/grub" || true
fi
# Plymouth default theme = nx
# NOTE: the initramfs plymouth hook resolves the theme ONLY via the
# default.plymouth alternative (priority must beat bgrt's 110), and
# plymouthd.conf alone does not get theme files into the initramfs.
if [ -d "$ROOTFS/usr/share/plymouth/themes/nx" ]; then
  mkdir -p "$ROOTFS/etc/plymouth"
  printf '[Daemon]\nTheme=nx\nShowDelay=0\n' > "$ROOTFS/etc/plymouth/plymouthd.conf"
  chroot "$ROOTFS" update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/nx/nx.plymouth 200 || true
  chroot "$ROOTFS" update-alternatives --set default.plymouth /usr/share/plymouth/themes/nx/nx.plymouth || true
fi
# dconf system databases (desktop + gdm defaults actually compiled)
mount -t proc proc "$ROOTFS/proc" 2>/dev/null || true
chroot "$ROOTFS" dconf update 2>/dev/null || echo "WARN: dconf not in rootfs (slim) — defaults ship as files and compile on full installs"
umount -lf "$ROOTFS/proc" 2>/dev/null || true
mkdir -p "$ROOTFS/var/crash"  # casper-bottom expects it; avoids live-boot warnings
# Regenerate initramfs AFTER branding so casper + the NX plymouth theme are baked in
KV=$(ls "$ROOTFS/boot" | grep -oE 'vmlinuz-.*' | head -1 | sed 's/vmlinuz-//')
mount -t proc proc "$ROOTFS/proc" 2>/dev/null || true
chroot "$ROOTFS" update-initramfs -u -k "$KV"
umount -lf "$ROOTFS/proc" 2>/dev/null || true
# first-boot driver check on
ln -sf /usr/lib/systemd/system/nx-driver-check.service "$ROOTFS/etc/systemd/system/multi-user.target.wants/nx-driver-check.service" 2>/dev/null || true
mkdir -p "$ROOTFS/opt/nx-modules"
# strip Ubuntu visual identity leftovers that ship in the base
rm -f "$ROOTFS/usr/share/backgrounds/"*.jpg 2>/dev/null || true
ls "$ROOTFS/usr/share/plymouth/themes/" "$ROOTFS/usr/share/themes/" 2>/dev/null
# Overlay copies inherit this environment's nogroup/660-2770 modes — normalize
# now (stage 04 repeats it right before mksquashfs as the hard gate).
./scripts/fix-permissions.sh
echo "== branding done"
