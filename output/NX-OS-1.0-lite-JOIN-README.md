# NX OS Lite v1.0.0-lite — ISO split parts (join instructions)

The Lite ISO (1,496,977,408 bytes) is split into 2 parts because a single
connection in this environment cannot upload more than ~1.1 GB:

- `NX-OS-1.0-lite.iso.part00` — 748,488,704 bytes
- `NX-OS-1.0-lite.iso.part01` — 748,488,704 bytes

## Join (Windows — Command Prompt)

    copy /b NX-OS-1.0-lite.iso.part00+NX-OS-1.0-lite.iso.part01 NX-OS-1.0-lite.iso

## Join (Windows — PowerShell)

    cmd /c copy /b NX-OS-1.0-lite.iso.part00+NX-OS-1.0-lite.iso.part01 NX-OS-1.0-lite.iso

## Join (Linux / macOS)

    cat NX-OS-1.0-lite.iso.part00 NX-OS-1.0-lite.iso.part01 > NX-OS-1.0-lite.iso

## Verify after joining

SHA-256 must be exactly:

    38682768261124f9388a827a7d38f74b482939fd1d26226b912f0ad863785eb5

Windows (PowerShell):

    Get-FileHash NX-OS-1.0-lite.iso -Algorithm SHA256

Linux:

    sha256sum NX-OS-1.0-lite.iso

The split was verified locally on 2026-12-04: re-joining the two parts
reproduces the original ISO byte-for-byte (same SHA-256 as above).
