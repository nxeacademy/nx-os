#!/bin/bash
# Stage 4: assemble the bootable hybrid ISO (BIOS + UEFI) from the rootfs.
set -euo pipefail; cd "$(dirname "$0")/.."; . scripts/config.sh
echo "== [4/5] ISO assembly -> $OUTDIR/$ISO_NAME"
rm -rf "$ISODIR"; mkdir -p "$ISODIR"/{casper,boot/grub,EFI/BOOT,.disk}
KV=$(ls "$ROOTFS/boot" | grep -oE 'vmlinuz-.*' | head -1 | sed 's/vmlinuz-//')
cp "$ROOTFS/boot/vmlinuz-$KV" "$ISODIR/casper/vmlinuz"
cp "$ROOTFS/boot/initrd.img-$KV" "$ISODIR/casper/initrd"
( cd "$ROOTFS" && dpkg-query -W --showformat='${Package} ${Version}\n' ) > "$ISODIR/casper/filesystem.manifest" 2>/dev/null || true
# Root-cause fix (2026-12-04): normalize permissions before imaging or the
# squashfs inherits nogroup/2770 system dirs and non-root services fail.
./scripts/fix-permissions.sh
# Exclude the CONTENTS of the pseudo-filesystem/build dirs but keep the empty
# directories themselves: casper's run-init move-mounts /sys /proc /dev /run
# onto /root/<dir> and dies ("Attempted to kill init") if they don't exist in
# the squashfs (verified bug, 2026-12-04).
mksquashfs "$ROOTFS" "$ISODIR/casper/filesystem.squashfs" -comp zstd -b 1M -noappend -wildcards \
  -e 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*' 'var/lib/apt/lists/*' 'var/cache/apt/*' >/dev/null
printf "%s" "$(du -sx --block-size=1 "$ROOTFS" | cut -f1)" > "$ISODIR/casper/filesystem.size"
DISPLAY_NAME="NX OS 1.0"; [ "$PROFILE" = lite ] && DISPLAY_NAME="NX OS Lite 1.0"
echo "$DISPLAY_NAME \"Noble\" - Release amd64 ($(date +%Y%m%d))" > "$ISODIR/.disk/info"
touch "$ISODIR/.disk/base_installable"; echo "full" > "$ISODIR/.disk/cd_type"
cp -a "$ROOTFS/boot/grub/themes" "$ISODIR/boot/grub/" 2>/dev/null || true
cat > "$ISODIR/boot/grub/grub.cfg" << G
set timeout=8
set default=0
insmod all_video
insmod gfxterm
insmod png
set gfxmode=1280x720,1024x768,auto
terminal_output gfxterm
if [ -f /boot/grub/themes/nx/theme.txt ]; then set theme=/boot/grub/themes/nx/theme.txt; fi
menuentry "$DISPLAY_NAME — Try or Install" {
  linux /casper/vmlinuz boot=casper quiet splash console=tty0 console=ttyS0 ---
  initrd /casper/initrd
}
menuentry "$DISPLAY_NAME — Safe Graphics" {
  linux /casper/vmlinuz boot=casper nomodeset console=tty0 console=ttyS0 ---
  initrd /casper/initrd
}
menuentry "Check memory (memtest)" {
  linux16 /boot/memtest86+.bin
}
G
[ -f "$ROOTFS/boot/memtest86+x64.bin" ] && cp "$ROOTFS/boot/memtest86+x64.bin" "$ISODIR/boot/memtest86+.bin" || sed -i '/memtest/d' "$ISODIR/boot/grub/grub.cfg"
# embedded config for standalone images
printf 'search --no-floppy --file /.disk/info --set=root\nset prefix=($root)/boot/grub\nconfigfile $prefix/grub.cfg\n' > work/embed.cfg
grub-mkstandalone -O x86_64-efi -o "$ISODIR/EFI/BOOT/BOOTX64.EFI" "boot/grub/grub.cfg=$PWD/work/embed.cfg" >/dev/null
# EFI eltorito image
dd if=/dev/zero of="$ISODIR/boot/grub/efi.img" bs=1M count=8 >/dev/null 2>&1
mkfs.vfat -F 12 "$ISODIR/boot/grub/efi.img" >/dev/null
mmd -i "$ISODIR/boot/grub/efi.img" ::/EFI ::/EFI/BOOT
mcopy -i "$ISODIR/boot/grub/efi.img" "$ISODIR/EFI/BOOT/BOOTX64.EFI" ::/EFI/BOOT/BOOTX64.EFI
# BIOS eltorito image — grub-mkimage with the canonical restricted module list
# (grub-mkstandalone embeds every module and overflows the 0x78000 core limit)
grub-mkimage -O i386-pc -o work/core.img -p /boot/grub -c work/embed.cfg \
  biosdisk iso9660 part_gpt part_msdos normal boot linux configfile loopback chain \
  ls search search_label search_fs_uuid search_fs_file gfxterm gfxterm_background \
  gfxterm_menu test all_video loadenv exfat ext2 ntfs udf png jpeg gettext >/dev/null
cat /usr/lib/grub/i386-pc/cdboot.img work/core.img > "$ISODIR/boot/grub/eltorito.img"
( cd "$ISODIR" && find . -type f ! -name md5sum.txt -print0 | sort -z | xargs -0 md5sum > md5sum.txt )
mkdir -p "$OUTDIR"
xorriso -as mkisofs -iso-level 3 -full-iso9660-filenames -volid "NX_OS_1.0" \
  -b boot/grub/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table \
  --grub2-boot-info \
  -eltorito-alt-boot -e boot/grub/efi.img -no-emul-boot \
  -isohybrid-gpt-basdat -o "$OUTDIR/$ISO_NAME" "$ISODIR" >/dev/null 2>&1
ls -la "$OUTDIR/$ISO_NAME"; sha256sum "$OUTDIR/$ISO_NAME" | tee "$OUTDIR/$ISO_NAME.sha256"
echo "== ISO done"
