#!/bin/bash
# Check platform-tools repositories and build status.
# Usage: ./check-platform-tools.sh <pt-dir>

set -e

if [ $# -ne 1 ]; then
    echo "Usage: $0 <pt-dir>"
    exit 1
fi

PT_DIR="$1"
REPOS_DIR="${PT_DIR}/src"
DEPLOY_DIR="${PT_DIR}/target/deploy"

REQUIRED_REPOS=(
    "solana-rust"
    "solana-cargo"
    "solana-llvm"
    "solana-newlib"
    "solana-compiler-builtins"
)

REQUIRED_BINARIES=(
    "rust/bin/rustc"
    "rust/bin/cargo"
    "llvm/bin/clang"
    "llvm/bin/ld.lld"
    "llvm/bin/llvm-ar"
    "llvm/bin/llvm-objcopy"
)

for repo in "${REQUIRED_REPOS[@]}"; do
    [ -e "${REPOS_DIR}/${repo}" ] || { echo "Error: ${repo} not found"; exit 1; }
done

[ -d "$DEPLOY_DIR" ] || { echo "Error: Platform tools not built"; exit 1; }

for binary in "${REQUIRED_BINARIES[@]}"; do
    [ -f "${DEPLOY_DIR}/${binary}" ] || { echo "Error: $(basename "$binary") not found"; exit 1; }
done

echo "✅ platform-tools ready"