# NX OS build configuration — single source of truth.
NX_NAME="NX OS"; NX_VERSION="${NX_VERSION:-1.0}"; NX_ID="nxos"  # env-overridable: v1.1 Lite builds run with NX_VERSION=1.1
UBUNTU_SUITE="noble"                      # Ubuntu 24.04 LTS
UBUNTU_MIRROR="${NX_MIRROR:-http://azure.archive.ubuntu.com/ubuntu}"
ARCH="amd64"
PROFILE="${PROFILE:-slim}"                # slim = VM-verifiable here; full = complete desktop
ROOTFS="${NX_ROOTFS:-/var/nx-os-build/rootfs}"
ISODIR="${NX_ISODIR:-/var/nx-os-build/iso}"
OUTDIR="${NX_OUTDIR:-$PWD/output}"
ISO_NAME="NX-OS-${NX_VERSION}-${PROFILE}.iso"
LIVE_USER="nxos"; LIVE_HOST="nx-os"
