#!/bin/bash
# Build and install toolchain with required components.
# Usage: install-toolchain.sh <toolchain-dir-name> <tags-yml-key> <toolchain-dir>
#        install-toolchain.sh --update <toolchain-dir>

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

source "${SCRIPT_DIR}/read_tags_yml.sh"

if [[ "$1" == "--update" ]]; then
    if [ $# -ne 2 ]; then
        echo "Usage: $0 --update <toolchain-dir>"
        exit 1
    fi
    TOOLCHAIN_DIR="$2"
    cd "$TOOLCHAIN_DIR" && git pull
    exit 0
fi

if [ $# -ne 3 ]; then
    echo "Usage: $0 <toolchain-dir-name> <tags-yml-key> <toolchain-dir>"
    echo "Example: $0 aya-bpf-linker aya-bpf-linker /path/to/toolchains/aya-bpf-linker"
    exit 1
fi

TOOLCHAIN_DIR_NAME="$1"
TAGS_YML_KEY="$2"
TOOLCHAIN_DIR="$3"

if [ ! -e "$TOOLCHAIN_DIR" ]; then
    echo "Error: Repository not found at $TOOLCHAIN_DIR"
    echo "Please clone or symlink the $TOOLCHAIN_DIR_NAME repository to this location"
    exit 1
fi

TARGET_COMMIT=$(read_tag "$TAGS_YML_KEY")
if [ -n "$TARGET_COMMIT" ]; then
    cd "$TOOLCHAIN_DIR"
    CURRENT_COMMIT=$(git rev-parse HEAD)
    if [ "$CURRENT_COMMIT" != "$TARGET_COMMIT" ]; then
        echo "Checking out commit $TARGET_COMMIT"
        git fetch --all
        git checkout "$TARGET_COMMIT"
    fi
fi

rustup toolchain list | grep -q "^nightly-" || rustup install nightly
rustup component list --toolchain nightly 2>/dev/null | grep -q "rust-src (installed)" || rustup component add rust-src --toolchain nightly

cd "$TOOLCHAIN_DIR"
cargo build --release

echo "✅ ${TOOLCHAIN_DIR_NAME} installed"
