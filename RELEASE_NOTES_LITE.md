# NX OS 1.0 Lite — v1.0.0-lite

The light edition of NX OS: a fast, small Linux desktop based on Ubuntu 24.04 LTS (noble), with full NX OS identity and branding — made for older and low-spec PCs.

## What's inside

- **Desktop:** XFCE + LightDM with the NX theme, NX icons, NX wallpaper and NX panel layout — no Ubuntu visual identity anywhere (GRUB theme, Plymouth splash, login screen, desktop, os-release all say NX OS).
- **Drivers that find themselves:** linux-firmware, Intel/AMD microcode, `ubuntu-drivers` auto-detection, DKMS, fwupd — plus **NX Driver Check** on first boot, which reports your hardware's driver status and only installs on your say-so. Printer support (CUPS) is offered on demand when a printer is detected, to keep Lite small.
- **Security tools (exactly two, preinstalled):** `nmap` and `tcpdump` — for authorized testing on your own networks only. **Metasploit is NOT preinstalled**; NX Welcome offers a one-click on-demand installer module if you want it.
- **Install anything:** full APT is set up and working — Ubuntu noble `main restricted universe multiverse` + updates + security. Install by command (`sudo apt install ...`) or by GUI: **Synaptic**, **Software & Updates** (software-properties-gtk) and **GDebi** are preinstalled.
- **Installer:** Calamares with NX branding.
- **Everyday apps:** Thunar file manager, XFCE Terminal, Mousepad editor, Ristretto image viewer, NX Welcome app with a module area for future tools.

## Size & requirements

- ISO: ~1.4 GB
- Minimum RAM: 2 GB (verified booting and running in a 2 GB VM; ~434 MB used at idle desktop in testing)
- Disk: 25 GB recommended for a VM install

## Verification (zero-bug gate)

Verified in QEMU with two consecutive clean verification cycles before release: boot-to-login check plus an in-guest check (login as the live user, `systemctl --failed` = 0 units, all spec packages present/absent as specified). Evidence is in the repo under `qa/` (serial logs, guest transcripts, screenshots) and in `BUILD_LITE.md`.

## Honest limitations

- The ISO is **unsigned** (no Secure Boot signature); disable Secure Boot or enroll as needed.
- Verified in QEMU (TCG emulation) only — not yet smoke-tested on physical hardware.
- Based on Ubuntu 24.04 LTS; upstream open-source licenses apply. NX OS is not affiliated with Canonical/Ubuntu — all Ubuntu branding is removed, as their trademark policy requires.
- Live-session password: the live user `nxos` has an empty password by design (standard live-image behaviour); install to disk for a real account password.

## Download

- `NX-OS-1.0-lite.iso` — bootable hybrid ISO (BIOS + UEFI)
- `NX-OS-1.0-lite.iso.sha256` — checksum file
