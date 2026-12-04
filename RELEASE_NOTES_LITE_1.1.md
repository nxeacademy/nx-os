# NX OS 1.1 Lite — v1.1.0-lite

The light edition of NX OS gets its built-in AI assistant, plus a full
issue-fix pass (network/DNS included). Same base: Ubuntu 24.04 LTS (noble),
XFCE + LightDM, full NX OS identity and branding — made for older and
low-spec PCs.

## What's new — NX Assistant

- **Built-in AI assistant**, in the applications menu and in NX Welcome.
- Powered by **NVIDIA's API** (OpenAI-compatible). Bring your own key:
  open NX Assistant → **Settings**, paste your NVIDIA API key
  (get one free at **build.nvidia.com**). The key is stored only on your
  computer in `~/.config/nx-assistant/config.json` with `0600`
  permissions; no key is shipped in the image.
- **All NVIDIA models, live:** the model picker is filled from NVIDIA's
  live model list every time you open or refresh it — every model NVIDIA
  offers right now is selectable, with search. Default:
  `nvidia/nemotron-3-ultra-550b-a55b`.
- **Streaming chat:** answers appear token by token; the **Stop** button
  halts a stream immediately; **Clear** resets the conversation.
- Honest errors: a wrong key says so (401), busy servers are retried,
  network problems are explained in plain language — no silent failures.
- Safety by design: commands the assistant suggests are **copyable text
  only** — NX Assistant never runs commands itself.

## Issues fixed in this release

(Full list with root causes and verification evidence: BUILD_LITE_1.1.md
in the repository.)

- Network/DNS in live sessions fixed and proven in-guest: DNS resolution
  and `apt-get update` now complete inside the verified guest.
- Every other issue found in a full guest audit (services, journal,
  desktop session, driver check, installer) is listed in the build report.

## Unchanged from 1.0 (by design)

- Only `nmap` + `tcpdump` preinstalled; Metasploit stays an optional
  on-demand module in NX Welcome; printer stack (CUPS) on demand.
- Full APT (noble main/restricted/universe/multiverse + updates +
  security), Synaptic, Software & Updates and GDebi preinstalled.
- Calamares installer with NX branding; NX Driver Check on first boot.

## Size & requirements

- ISO: ~1.4 GB; minimum RAM 2 GB (idle desktop ~430 MB in testing).

## Honest limitations

- The ISO is **unsigned** (no Secure Boot signature).
- Verified in QEMU (TCG emulation) only — not yet smoke-tested on
  physical hardware.
- NX Assistant needs an internet connection and **your own NVIDIA API
  key**; without a key it explains how to get one instead of failing
  silently.
- Based on Ubuntu 24.04 LTS; upstream open-source licenses apply. NX OS
  is not affiliated with Canonical/Ubuntu.

## Download

- `NX-OS-1.1-lite.iso` — bootable hybrid ISO (BIOS + UEFI)
- `NX-OS-1.1-lite.iso.sha256` — checksum file
