# NX OS Lite — spec (Boss's order, 2026-12-04)

Boss ordered a Lite version after the size discussion. Lite is a SEPARATE profile
(`PROFILE=lite`), built in its own rootfs (`/var/nx-os-build/rootfs-lite`) so it
never disturbs the slim/full builds. Output ISO: `NX-OS-1.0-lite.iso`.

## Design
- Desktop: XFCE + LightDM (instead of GNOME + GDM) with the NX theme, NX icons,
  NX wallpaper, panel + top-bar layout styled to feel familiar like Ubuntu's
  dock/top-bar, but visibly NX OS.
- Drivers: KEEP the auto-detection stack (ubuntu-drivers-common, fwupd, dkms,
  intel/amd microcode, linux-firmware) and the first-boot NX Driver Check.
  TRIMMED: CUPS + gutenprint printer stack is NOT preinstalled in Lite — the
  Driver Check offers it on demand when a printer is detected.
- Apps: Thunar files, XFCE terminal, Mousepad editor, Ristretto image viewer,
  browser + software store are NOT preinstalled heavy versions — installable
  on demand via apt / GNOME Software alternative (pamac-style prompt in NX
  Welcome). NX Welcome app included, module area kept.
- Installer: Calamares with NX branding (same as other profiles).
- Security tools (Boss's exact order, 2026-12-04): ONLY **nmap** and **tcpdump**
  preinstalled in Lite. **Metasploit is OPTIONAL** — not preinstalled; provide a
  one-click on-demand installer module in NX Welcome (official Rapid7 repo/script,
  since metasploit-framework is not in the Ubuntu repos). No other hacking tools.
  Include an "authorized testing only" note in NX Welcome next to these tools.
- Package access (Boss's order, 2026-12-04): full APT set up and working —
  Ubuntu noble main/restricted/universe/multiverse + updates + security repos
  enabled in the shipped system, so Boss can install anything by command
  (`sudo apt install ...`) AND by GUI: Synaptic Package Manager preinstalled,
  plus Software & Updates (software-properties-gtk) for managing repos and
  GDebi for installing downloaded .deb files by double-click.

## Targets (estimates, to be verified against the real ISO)
- ISO: ~700 MB – 1 GB
- Installed on disk: ~1.8 – 2.5 GB
- Idle RAM: ~600 MB – 1 GB; minimum PC RAM 2 GB, recommended 4 GB

## Trade-offs (told to Boss)
Advantages: much smaller ISO, installs/runs on old low-spec PCs, faster boot,
less RAM/disk, faster download and VM testing.
Disadvantages: XFCE look/animations simpler than GNOME (less premium feel,
no GNOME extensions/app-grid), fewer preinstalled apps (install on demand),
printer stack on-demand only, some GNOME-specific conveniences missing.

## QA
Same zero-bug rule: QEMU boot test + two consecutive clean verification
cycles before the Lite ISO is called done. Results in qa/ + BUILD report.
