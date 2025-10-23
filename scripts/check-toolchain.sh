#!/bin/bash
# Check toolchain repository and installation status.
# Usage: check-toolchain.sh <toolchain-dir-name> <binary-name>

set -e

if [ $# -ne 2 ]; then
    echo "Usage: $0 <toolchain-dir-name> <binary-name>"
    echo "Example: $0 aya-bpf-linker bpf-linker"
    exit 1
fi

TOOLCHAIN_DIR_NAME="$1"
BINARY_NAME="$2"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TOOLCHAIN_DIR="${PROJECT_ROOT}/toolchains/${TOOLCHAIN_DIR_NAME}"
TOOLCHAIN_BINARY="${TOOLCHAIN_DIR}/target/release/${BINARY_NAME}"

[ -e "$TOOLCHAIN_DIR" ] || { echo "Error: $TOOLCHAIN_DIR not found"; exit 1; }
[ -f "$TOOLCHAIN_BINARY" ] || { echo "Error: $BINARY_NAME not installed"; exit 1; }
rustup component list --toolchain nightly 2>/dev/null | grep -q "rust-src (installed)" || { echo "Error: rust-src not installed"; exit 1; }

echo "✅ ${TOOLCHAIN_DIR_NAME} ready"
