#!/bin/bash
# Install pinocchio dependency from Blueshift with edition 2021 patch.
# Usage: ./install-pinocchio.sh <upstream-dir>
#        ./install-pinocchio.sh --update

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PINOCCHIO_LINK="${PROJECT_ROOT}/pinocchio"

source "${SCRIPT_DIR}/read_tags_yml.sh"

if [[ "$1" == "--update" ]]; then
    if [ $# -ne 2 ]; then
        echo "Usage: $0 --update <upstream-dir>"
        exit 1
    fi
    UPSTREAM_DIR="$2"
    cd "$UPSTREAM_DIR" && git pull
    exit 0
fi

if [ $# -ne 1 ]; then
    echo "Usage: $0 <upstream-dir>"
    exit 1
fi

UPSTREAM_DIR="$1"

if [ ! -e "$UPSTREAM_DIR" ]; then
    echo "Error: Repository not found at $UPSTREAM_DIR"
    echo "Please clone or symlink the upstream-pinocchio-escrow repository to this location"
    exit 1
fi

TARGET_COMMIT=$(read_tag "upstream-pinocchio-escrow")
if [ -n "$TARGET_COMMIT" ]; then
    cd "$UPSTREAM_DIR"
    CURRENT_COMMIT=$(git rev-parse HEAD)
    if [ "$CURRENT_COMMIT" != "$TARGET_COMMIT" ]; then
        echo "Checking out commit $TARGET_COMMIT"
        git fetch --all
        git checkout "$TARGET_COMMIT"
    fi
fi

rm -rf "$PINOCCHIO_LINK"
cp -r "${UPSTREAM_DIR}/crates/pinocchio" "$PINOCCHIO_LINK"

sed -i 's/edition = "2024"/edition = "2021"/' "${PINOCCHIO_LINK}/Cargo.toml"

echo "✅ pinocchio installed (edition 2021)"
