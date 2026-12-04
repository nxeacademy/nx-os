# NX OS

**NX OS 1.0** — a Linux operating system based on Ubuntu 24.04 LTS, with its own identity,
its own full desktop theme, and hardware drivers that detect themselves.

> Simple. Fast. Yours.

## What makes it NX OS (not Ubuntu with a sticker)
- **Identity everywhere** — `NX OS 1.0` in os-release, boot menu (GRUB theme), boot splash
  (Plymouth), login screen (GDM), desktop and Settings ▸ About.
- **Full NX theme** — custom GTK 3/4 + GNOME Shell theme (deep navy `#0A0D29`, panel
  `#171D42`, violet `#7328FA`), NX icon theme, NX wallpaper set, dock on the left,
  dark by default. No Ubuntu/Yaru visual identity.
- **Drivers, handled** — linux-firmware, Intel/AMD microcode, `ubuntu-drivers`
  auto-detection, DKMS, fwupd, CUPS printing — plus **NX Driver Check**, a first-boot
  service and app that scans your hardware and reports exactly which drivers you have
  and which are recommended. It never installs anything without your say-so
  (`sudo nx-driver-check --install`).

## NX OS Lite — v1.0.0-lite (released)

The light edition for older PCs: XFCE + LightDM with the full NX identity,
the same driver auto-detection stack, only **nmap + tcpdump** preinstalled
(Metasploit is an on-demand NX Welcome module, never preinstalled), no CUPS
(on demand via NX Driver Check), and full APT (noble main/restricted/
universe/multiverse + updates + security) with Synaptic, Software & Updates
and GDebi for GUI installs. ISO ~1.4 GB, runs in 2 GB RAM (~430 MB used at
the idle desktop in verification).

- **Download:** GitHub Releases — tag `v1.0.0-lite`
- **Spec:** `LITE.md` · **Build & verification report:** `BUILD_LITE.md`
- **Verification:** two consecutive clean QEMU cycles (boot + in-guest
  checks, zero failed systemd units) — evidence under `qa/` (cycles 7–8).

## Build it yourself
```bash
sudo ./build.sh          # slim profile: bootable, QEMU-verified in CI-sized VMs
PROFILE=full sudo ./build.sh   # full desktop (needs ~20 GB free disk)
```
Pipeline: `scripts/01` debootstrap rootfs → `02` branding/theme pack → `03` driver-stack
verification (fails the build if a driver package is missing) → `04` hybrid BIOS+UEFI ISO →
`05` QEMU boot verification with screenshots + serial-console evidence in `qa/`.

## Layout
- `PLAN.md` — master plan & phases
- `BUILD_REPORT.md` — build evidence, verification cycles, honest limitations
- `branding/overlay/` — the complete NX identity/theme/driver pack applied to the rootfs
- `assets/` — logo, wallpapers, generators (`make-assets.py`, `make-icons.py`)
- `scripts/` — the reproducible pipeline

## Honest notes
NX OS is a distribution built on Ubuntu (GPL and other open licenses apply upstream);
it is not a from-scratch kernel. Windows apps do not run natively.
