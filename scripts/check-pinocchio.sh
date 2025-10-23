#!/bin/bash
# Check pinocchio dependency installation status.
# Usage: ./check-pinocchio.sh <upstream-dir> <pinocchio-link>

set -e

if [ $# -ne 2 ]; then
    echo "Usage: $0 <upstream-dir> <pinocchio-link>"
    exit 1
fi

UPSTREAM_DIR="$1"
PINOCCHIO_LINK="$2"

[ -e "$UPSTREAM_DIR" ] || { echo "Error: $UPSTREAM_DIR not found"; exit 1; }
[ -d "$PINOCCHIO_LINK" ] || { echo "Error: pinocchio not installed"; exit 1; }
[ -f "${PINOCCHIO_LINK}/Cargo.toml" ] || { echo "Error: pinocchio Cargo.toml not found"; exit 1; }

grep -q 'edition = "2021"' "${PINOCCHIO_LINK}/Cargo.toml" || { echo "Error: pinocchio edition not patched"; exit 1; }

echo "✅ pinocchio ready"
