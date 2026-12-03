# NX OS — Master Plan (v1 draft, 2026-12-04)
Boss's order: a Linux-based operating system named **NX OS**, UI in the style of Ubuntu but clearly different and our own.

## 1. Base
- Ubuntu 24.04 LTS base (kernel, drivers, package ecosystem) — remastered, NOT from scratch.
- Identity changed everywhere: /etc/os-release + lsb-release = "NX OS", own versioning (NX OS 1.0).

## 2. UI — Ubuntu-like, but NX OS's own
- GNOME desktop as the base shell (familiar Ubuntu feel: dock + top bar + app grid).
- Custom NX theme: own colour palette + GTK/Shell theme, own icon set, own wallpapers.
- Custom dock layout, top-bar branding, app-grid NX logo.
- Boot experience: GRUB theme, Plymouth splash with NX logo animation, GDM login branding.
- Settings > About shows NX OS name, logo, version.

## 3. Preinstalled apps (v1)
- Browser (Firefox), Files, Terminal, Text Editor, Settings, Software store (GNOME Software),
  Calculator, Calendar, Image viewer, Media player, Screenshot tool.
- NX Welcome app on first boot (what is NX OS, quick settings, module slots for future tools).
- Future-proof: an /opt/nx-modules area + Welcome-app module page so new tools can be added later.

## 4. Installer & image
- Calamares installer with full NX OS branding (slides, logo, colours).
- Output: bootable NX-OS-1.0.iso (BIOS + UEFI), live session + install option.
- Optional Phase 7: Windows EXE launcher (bundled QEMU + ISO) to run NX OS from one EXE click.

## 5. Build pipeline
- Scripted, reproducible build in this workspace (debootstrap/chroot + live-build style scripts).
- Every ISO verified in QEMU: boot test, live desktop screenshot review, install test.
- Repo: github.com/nxeacademy/nx-os (build scripts + theme assets), ISO as GitHub Release asset
  (or Drive if over release size limits).

## 6. Phases
1. Base ISO boots in QEMU (stock Ubuntu base, NX OS identity strings).
2. Branding pack: os-release, GRUB, Plymouth, GDM, wallpaper, logo.
3. NX UI theme: GTK/Shell theme, icons, dock/top-bar layout.
4. Apps + NX Welcome app.
5. Calamares installer branding + full install test in QEMU.
6. Polish + two clean verification cycles -> NX OS 1.0 ISO release.
7. (Optional, on Boss's word) EXE launcher edition.

## Honest limits
- It is a Linux distribution based on Ubuntu — not a from-scratch kernel.
- Windows apps do not run natively (Wine can be added later as a module).
- ISO size ~2-4 GB; hardware driver coverage = Ubuntu's.

## ADDENDUM (Boss, 2026-12-04) — Drivers + NX Virtual
- DRIVERS: include all needed drivers/firmware in NX OS with hardware AUTO-DETECTION:
  linux-firmware, microcode (intel/amd), broad Wi-Fi/BT/GPU/NVIDIA (nouveau + proprietary via
  ubuntu-drivers autoinstall), printers (CUPS + gutenprint), DKMS support, and a first-boot
  "NX Driver Manager" check that detects hardware and offers missing drivers.
- TWO JOBS confirmed by Boss: (1) NX OS, (2) NX Virtual (below).

# NX Virtual — Master Plan (v1 draft, 2026-12-04)
Boss's own VirtualBox-like app, proper structure, to boot NX OS and other ISOs.
- Form: Windows desktop app (Win10/11 x64), Setup + Portable EXE, NX branding/icon.
- Engine: QEMU bundled inside (the proven hypervisor engine — same approach as other managers;
  we build the full manager app/UI/structure ourselves, we do not write a hypervisor from scratch).
  Uses hardware acceleration (WHPX/Hyper-V on Windows) when available, falls back to emulation.
- VirtualBox-style structure: VM list sidebar, Create-VM wizard (name, OS type, RAM, CPU cores,
  virtual disk size), Settings per VM (boot order, ISO/CD attach, network NAT/bridged, display,
  shared folder), Start / Pause / Reset / Power Off, Snapshots (qcow2), VM console window,
  status bar with RAM/CPU of the VM.
- One-click "Run NX OS": if the NX OS ISO is present, a ready preset creates + boots it.
- Data: VM configs in its own app folder (portable), disks as .qcow2.
- Build: .NET 8 (WinForms) or Electron — builder picks the stack that ships reliably via
  GitHub Actions windows-latest; repo nxeacademy/nx-virtual; releases like NX Cartoon Studio.
- Verification: unit tests for VM config + QEMU command building; CI Windows build green;
  a headless QEMU boot smoke test of a tiny ISO where the environment allows; honest limits
  (unsigned EXE, acceleration depends on the user's PC virtualization being enabled).

## SCOPE UPDATE (Boss, 2026-12-04) — Phase 3 pulled in + zero-bug standard
- Phase 3 (FULL inbuilt UI/theme change) is IN SCOPE for the current build, not deferred:
  complete NX GTK + GNOME Shell theme, NX icon theme, dock/top-bar/app-grid styling, GDM/lock
  theme, GRUB theme, Plymouth, wallpaper set, About identity — no stock Ubuntu visual identity.
- ZERO-BUG STANDARD: nothing is "done" until TWO consecutive fully clean verification cycles
  pass (clean build, QEMU boot to desktop/login, theme evidence, driver check runs, install
  test where the environment allows). Any bug restarts the cycles. Results recorded in
  BUILD_REPORT.md + qa/.

## ADDENDUM (Boss, 2026-12-04) — NX OS Lite
- Boss ordered a LITE version (separate PROFILE=lite, own rootfs, NX-OS-1.0-lite.iso):
  XFCE + LightDM instead of GNOME, NX theme/icons/wallpaper kept, driver auto-detection
  stack kept, printer stack (CUPS/gutenprint) on-demand only via NX Driver Check,
  heavy apps on-demand. Full spec: LITE.md, packages: scripts/packages-lite.txt.
  Targets: ISO ~700 MB-1 GB, installed ~1.8-2.5 GB, idle RAM ~600 MB-1 GB, min RAM 2 GB.
- RELEASE CONFIRMATION (Boss, 2026-12-04): when everything is finished and verified,
  release ALL of it on GitHub — Lite release first (nxeacademy/nx-os), then the slim
  release, each with ISO + sha256 assets verified by gh release view.
- QA + BRANDING GATE (Boss reconfirmed, 2026-12-04): no release (Lite or Slim) until
  testing shows NO bugs under the two-clean-cycle rule, and TOTAL NX OS branding is
  verified with evidence (boot splash, login, desktop screenshots; os-release = NX OS;
  no Ubuntu visual identity anywhere, incl. LightDM on Lite).
