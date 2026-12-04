#!/bin/bash
# Permission normalization for the rootfs (root-cause fix, 2026-12-04).
#
# BUG: files/dirs created by the build scripts (heredocs, cp -a of the
# branding overlays, mkdir -p) inherit this build environment's group
# "nogroup" and restrictive modes (files 660, dirs 2770 setgid). Packed
# into the squashfs that made /, /etc, /usr and /boot drwxrws---
# root:nogroup — no "other" access at all. Every service that does NOT
# run as root then failed at boot in a restart loop:
#   - systemd-resolved.service  (runs as systemd-resolve)
#   - systemd-timesyncd.service (runs as systemd-timesync)
#   - user@1000 / user@105      (user managers run as that user)
# while root services (NetworkManager, cron, lightdm) looked fine, and
# the serial login prompt was still reached — which masked the bug.
#
# FIX: anything in group "nogroup" in the rootfs is a build artifact
# (no stock Ubuntu package ships system paths as root:nogroup with
# these modes): dirs -> 755, executables -> 755, plain files -> 644,
# group -> root. Known-secret files (shadow/gshadow/ssh keys) are
# root:shadow / root:root 640 and are NOT touched by this rule.
# Called at the end of stage 02 and again in stage 04 right before
# mksquashfs, so a rebuild can never reintroduce the bug.
set -euo pipefail; cd "$(dirname "$0")/.."; . scripts/config.sh
echo "== normalizing rootfs permissions (nogroup fix) -> $ROOTFS"
find "$ROOTFS" -group nogroup -type d -exec chmod 755 {} + 2>/dev/null || true
find "$ROOTFS" -group nogroup -type f -perm /u=x -exec chmod 755 {} + 2>/dev/null || true
find "$ROOTFS" -group nogroup -type f ! -perm /u=x -exec chmod 644 {} + 2>/dev/null || true
find "$ROOTFS" -group nogroup ! -type l -exec chgrp root {} + 2>/dev/null || true
find "$ROOTFS" -group nogroup -type l -exec chgrp -h root {} + 2>/dev/null || true
# Netplan configs must stay root-only (netplan refuses/warns on open perms).
if [ -d "$ROOTFS/etc/netplan" ]; then
  find "$ROOTFS/etc/netplan" -name '*.yaml' -exec chgrp root {} + 2>/dev/null || true
  find "$ROOTFS/etc/netplan" -name '*.yaml' -exec chmod 600 {} + 2>/dev/null || true
fi
# Top-level system dirs must always be world-traversable.
chmod 755 "$ROOTFS" "$ROOTFS/etc" "$ROOTFS/usr" "$ROOTFS/var" "$ROOTFS/opt" 2>/dev/null || true
chgrp root "$ROOTFS" "$ROOTFS/etc" "$ROOTFS/usr" "$ROOTFS/boot" 2>/dev/null || true
chmod 755 "$ROOTFS/boot" 2>/dev/null || true
LEFT=$(find "$ROOTFS" -group nogroup ! -type l 2>/dev/null | wc -l)
echo "   nogroup-owned entries left: $LEFT"
[ "$LEFT" = 0 ] || { echo "   WARN: $LEFT nogroup entries remain"; }
echo "== permissions normalized"
