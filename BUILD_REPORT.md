# NX OS — Build Report (Phase 1–2 + Phase 3 theme scope)

Date: 2026-12-04 (Asia/Dhaka) · Builder: Nento (subagent) · Profile verified end-to-end: **slim**
Repo: https://github.com/nxeacademy/nx-os

## Deliverable

| Item | Value |
|---|---|
| ISO | `output/NX-OS-1.0-slim.iso` |
| Size | 1,051,486,208 bytes (~1.05 GB) |
| SHA-256 | `5b35b936f5374683aebc07034af2f9b0bff9e0bf2651dba095e2228a0fcd30ee` |
| Base | Ubuntu 24.04 LTS (noble), kernel 6.8.0-31-generic, 478 packages (`output/rootfs-manifest.txt`) |
| Boot | Hybrid BIOS + UEFI (El Torito, GRUB 2), casper live system |
| Distribution | GitHub Release `v1.0.0-slim` on nxeacademy/nx-os (ISO + .sha256 attached) |

## Method (documented choice)

Reproducible **debootstrap → chroot → squashfs → xorriso** pipeline (not an ISO remaster),
because it is fully scriptable and re-runnable in this VM:

- `scripts/01-build-rootfs.sh` — debootstrap noble, chroot apt install (resumable, retry loops)
- `scripts/02-apply-branding.sh` — applies `branding/overlay/` + assets, compiles dconf, regenerates initramfs
- `scripts/03-drivers.sh` — fails the build unless the full driver stack is present in the rootfs
- `scripts/04-build-iso.sh` — squashfs (zstd), GRUB standalone EFI + `grub-mkimage` BIOS core (canonical restricted module list; mkstandalone overflows the 0x78000 El Torito core limit), md5sum, xorriso hybrid ISO
- `scripts/05-verify-qemu.sh` — QEMU/TCG boot check (serial getty + identity)

## Identity & branding pack (Phase 3 scope, applied by the pipeline)

- `/etc/os-release` + `lsb-release`: **NX OS 1.0** (ID=nxos, ID_LIKE=ubuntu debian); hostname `nx-os`; `/etc/issue` banner "NX OS 1.0"
- Custom **GTK 3/4 + GNOME Shell theme** `NX` (own navy/violet palette `#0A0D29`/`#171D42`/`#632AF8→#7328FA`, no Yaru/Ubuntu orange), **NX icon theme**, dconf defaults (NX themes, prefer-dark, left dock, NX wallpaper, favourites), GDM dconf profile + lock wallpaper
- **Wallpapers**: generated NX set (`assets/`, 1920×1080 desktop + lock + GRUB background), NX monogram logo (SVG + PNG 16–512)
- **Plymouth** theme `nx` (script module, NX logo) — registered as `default.plymouth` alternative at priority 200 (must beat bgrt's 110) and verified inside the initramfs; **GRUB theme** `nx` with NX background; GRUB menu title "NX OS 1.0 — Try or Install"
- NX Welcome + NX Driver Manager desktop entries; `nx-info` helper

## Drivers & auto-detection (Boss's order)

In the image: `linux-firmware`, `intel-microcode`, `amd64-microcode`, `ubuntu-drivers-common`,
`dkms`, `fwupd`, `pciutils`, `usbutils`, CUPS + `printer-driver-gutenprint`.
Stage 3 verifies each one in the rootfs and fails the build if any is missing — all OK.

**NX Driver Check** (`/usr/local/bin/nx-driver-check` + `nx-driver-check.service`, enabled for
multi-user target + GNOME autostart entry): on first boot it inventories PCI/USB hardware,
checks the core driver stack, lists `ubuntu-drivers` recommendations and fwupd devices, and
writes `/var/log/nx-driver-check.log`. Report-only by default; `--install` runs
`ubuntu-drivers autoinstall`. It reports honestly (0 recommendations on QEMU hardware).

## Verification — two consecutive clean cycles (Boss's zero-bug rule)

Final ISO (sha256 above), QEMU 8.2, TCG (no KVM in this VM), 1024 MB RAM:

| Check | Cycle 1 (`qa/cycle-1/`) | Cycle 2 (`qa/cycle-2/`) |
|---|---|---|
| ISO boots (GRUB → kernel → casper → systemd) | ✅ serial log full boot | ✅ |
| Serial getty banner | ✅ `NX OS 1.0 nx-os ttyS0` | ✅ |
| Login prompt | ✅ `nx-os login:` | ✅ `nx-os login:` |
| VGA console | ✅ `login.png`: "NX OS 1.0 nx-os tty1 / nx-os login:" | ✅ identical |

Interactive login test (`qa/login-test/`): logged in as live user `nxos` on the serial console —
`PRETTY_NAME="NX OS 1.0"`, hostname `nx-os`, `systemctl is-system-running` → **running**,
`nx-driver-check` → **enabled + active**, and its report (`qa/login-test/driver-report.log`)
shows the PCI inventory with kernel drivers in use and "RESULT: core driver stack present".

Note on `05-verify-qemu.sh`: its built-in serial logger does not reconnect when QEMU drops the
socket stream mid-boot, so it reported FAILED on healthy boots whose getty arrived after its
window. The passing cycles above were captured with a reconnecting logger
(same QEMU configuration); the guest evidence (serial banner + prompt + screenshots) is in `qa/`.

## Bugs found & fixed during this build (cycles restarted after each)

1. **Live boot panic — "/cow format specified as 'overlay' and no support found"** (root cause,
   found by instrumented initramfs debugging): our `casper.conf` set `BUILD_SYSTEM="NXOS"`.
   casper-helpers only sets `MP_QUIET="-q"` for Debian/Ubuntu; any other value makes MP_QUIET
   empty, so casper ran `modprobe "" -b overlay` (empty module name) → rc=1 → panic, even though
   the overlay module itself was present and loadable. Fix: `BUILD_SYSTEM="Ubuntu"` in
   `branding/overlay/etc/casper.conf` (casper-internal tag; all user-visible identity stays NX OS),
   with an explanatory comment in the file. Two workaround attempts (initramfs module preload,
   udev-settle premount hook) were tried first, correctly failed, and were removed.
2. **Plymouth theme missing from initramfs**: the initramfs hook resolves the theme only via the
   `default.plymouth` alternative; bgrt (priority 110) beat nx (100) after a plymouth upgrade.
   Fix: priority 200 + explicit `update-alternatives --set` in stage 2; verified `themes/nx/*`
   inside the initrd.
3. **GRUB BIOS core too big** (`core image is too big 0x181616 > 0x78000`): stage 4 now uses
   `grub-mkimage` with the canonical restricted module list instead of `grub-mkstandalone`.
4. **Overlay copy broke on usr-merged `/lib`**: systemd unit moved to `usr/lib/systemd/system/`.
5. **`/var/crash` missing** caused casper-bottom warnings in the live boot; stage 2 creates it.

## Honest limitations

- **Slim profile has no desktop**: it boots to a getty (by design — it is the minimal base).
  The Phase-3 desktop surface (GNOME Shell theme rendering, dock, app grid, GDM, Settings ▸ About)
  ships as files in the image but can only be *visually* verified in the **full** profile
  (ubuntu-desktop-minimal + GDM + Calamares), which needs a ~20 GB builder — this VM has 7.5 GB.
  The separate **Lite** profile (XFCE) covers a visual desktop on small hardware.
- **Install test not run**: the slim profile intentionally ships no installer (Calamares is a
  full-profile item); "Try or Install" boots the live system, installation is Phase 4/full work.
- **Cosmetic live-boot warnings** (non-fatal, slim-only): `glib-compile-schemas` absent (no GLib
  schemas in slim), snakeoil-cert FQDN notice, `apt-cdrom` finds no package pool on the disc
  (the ISO ships no `pool/` archive — packages install from network repositories).
- **Environment**: this VM was replaced mid-build (rootfs tree under /var was lost); the rootfs
  was recovered bit-for-bit from the previous ISO's squashfs and the pipeline re-run from there.
  QEMU here is TCG-only with a throttled shared CPU — a boot that takes ~1–2 min on hardware
  takes ~8–12 min here; timings in `qa/` reflect that.
- The live user `nxos` logs in with an empty password (standard casper live behaviour).

## Next phases (per PLAN.md)

- Phase 4: full profile on a bigger builder — GNOME desktop + Calamares installer with NX
  branding, install test in QEMU, desktop/app/theme screenshot QA (two clean cycles).
- Phase 5: NX Welcome module area expansion, update channel, signed releases.
- Phase 6: polish, documentation, 1.0 release.
- Phase 7 (optional): Windows EXE launcher with bundled QEMU.
