#!/bin/bash
# NX OS full pipeline: rootfs -> branding -> drivers -> ISO -> QEMU verify.
set -euo pipefail; cd "$(dirname "$0")"
./scripts/01-build-rootfs.sh
./scripts/02-apply-branding.sh
./scripts/03-drivers.sh
./scripts/04-build-iso.sh
./scripts/05-verify-qemu.sh "${1:-1}"
