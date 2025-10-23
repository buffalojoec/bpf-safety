#!/bin/bash
# Build platform-tools from local repositories.
# Usage: ./install-platform-tools.sh <pt-dir>
#        ./install-platform-tools.sh --update <pt-dir>

set -e

UPDATE_REPOS=false
if [[ "$1" == "--update" ]]; then
    UPDATE_REPOS=true
    if [ $# -ne 2 ]; then
        echo "Usage: $0 --update <pt-dir>"
        exit 1
    fi
    PT_DIR="$2"
else
    if [ $# -ne 1 ]; then
        echo "Usage: $0 <pt-dir>"
        exit 1
    fi
    PT_DIR="$1"
fi

HOST_TRIPLE=x86_64-unknown-linux-gnu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
REPOS_DIR="${PT_DIR}/src"
BUILD_DIR="${PT_DIR}/target"
DEPLOY_DIR="${BUILD_DIR}/deploy"
RUST_BUILD_DIR="${BUILD_DIR}/rust-build"

REQUIRED_REPOS=(
    "solana-rust"
    "solana-cargo"
    "solana-llvm"
    "solana-newlib"
    "solana-compiler-builtins"
)

for repo in "${REQUIRED_REPOS[@]}"; do
    [ -d "${REPOS_DIR}/${repo}" ] || { echo "Error: ${repo} not found"; exit 1; }
done

if [ "$UPDATE_REPOS" == "true" ]; then
    for repo in "${REQUIRED_REPOS[@]}"; do
        repo_path="${REPOS_DIR}/${repo}"
        if [ -d "${repo_path}/.git" ]; then
            (cd "$repo_path" && git pull --ff-only 2>/dev/null) || true
        fi
    done
fi

mkdir -p "${BUILD_DIR}"
mkdir -p "${DEPLOY_DIR}"

build_cargo() {
    cd "${REPOS_DIR}/solana-cargo"
    OPENSSL_STATIC=1 OPENSSL_LIB_DIR=/usr/lib/x86_64-linux-gnu OPENSSL_INCLUDE_DIR=/usr/include/openssl \
        cargo build --release
    mkdir -p "${DEPLOY_DIR}/rust/bin"
    cp target/release/cargo "${DEPLOY_DIR}/rust/bin/"
}

build_rust() {
    mkdir -p "${RUST_BUILD_DIR}"

    if [ ! -L "${RUST_BUILD_DIR}/rust" ]; then
        ln -s "${REPOS_DIR}/solana-rust" "${RUST_BUILD_DIR}/rust"
    fi

    cd "${RUST_BUILD_DIR}/rust"

    if grep -q 'enable-projects = "clang;lld;lldb"' config.toml 2>/dev/null; then
        sed -i.bak 's/enable-projects = "clang;lld;lldb"/enable-projects = "clang;lld"/' config.toml
    fi

    ./build.sh

    if [ -f "config.toml.bak" ]; then
        mv config.toml.bak config.toml
    fi

    mkdir -p "${DEPLOY_DIR}/rust/bin"
    mkdir -p "${DEPLOY_DIR}/rust/lib/rustlib/"

    cp -R build/${HOST_TRIPLE}/stage1/bin/* "${DEPLOY_DIR}/rust/bin/"
    cp "${REPOS_DIR}/solana-cargo/target/release/cargo" "${DEPLOY_DIR}/rust/bin/"
    cp -R build/${HOST_TRIPLE}/stage1/lib/rustlib/${HOST_TRIPLE} "${DEPLOY_DIR}/rust/lib/rustlib/"

    for target in sbf-solana-solana sbpf-solana-solana sbpfv1-solana-solana sbpfv2-solana-solana sbpfv3-solana-solana sbpfv4-solana-solana; do
        if [ -d "build/${HOST_TRIPLE}/stage1/lib/rustlib/${target}" ]; then
            cp -R "build/${HOST_TRIPLE}/stage1/lib/rustlib/${target}" "${DEPLOY_DIR}/rust/lib/rustlib/"
        fi
    done

    find . -maxdepth 6 -type f -path "./build/${HOST_TRIPLE}/stage1/lib/*" -exec cp {} "${DEPLOY_DIR}/rust/lib/" \;
}

copy_llvm() {
    local RUST_LLVM_DIR="${RUST_BUILD_DIR}/rust/build/${HOST_TRIPLE}/llvm"

    [ -d "${RUST_LLVM_DIR}/build/bin" ] || { echo "Error: LLVM not found in Rust build"; exit 1; }

    mkdir -p "${DEPLOY_DIR}/llvm/bin"
    mkdir -p "${DEPLOY_DIR}/llvm/lib"

    local llvm_tools=(
        "clang" "clang++" "clang-cl" "clang-cpp"
        "ld.lld" "llc" "lld" "lld-link"
        "llvm-ar" "llvm-objcopy" "llvm-objdump"
        "llvm-readelf" "llvm-readobj"
    )

    for tool in "${llvm_tools[@]}"; do
        if [ -f "${RUST_LLVM_DIR}/build/bin/${tool}" ]; then
            cp "${RUST_LLVM_DIR}/build/bin/${tool}" "${DEPLOY_DIR}/llvm/bin/"
        fi
    done

    if [ -d "${RUST_LLVM_DIR}/build/lib/clang" ]; then
        cp -R "${RUST_LLVM_DIR}/build/lib/clang" "${DEPLOY_DIR}/llvm/lib/"
    fi
}

build_newlib_version() {
    local version="$1"
    local NEWLIB_BUILD_DIR="${BUILD_DIR}/newlib_build_${version}"
    local NEWLIB_INSTALL_DIR="${BUILD_DIR}/newlib_${version}"

    mkdir -p "${NEWLIB_BUILD_DIR}"
    mkdir -p "${NEWLIB_INSTALL_DIR}"

    cd "${NEWLIB_BUILD_DIR}"

    local c_flags="-O2"
    if [[ "$version" != "v0" ]]; then
        c_flags="${c_flags} -mcpu=$version"
    fi

    CFLAGS="${c_flags}" \
    CC="${RUST_BUILD_DIR}/rust/build/${HOST_TRIPLE}/llvm/build/bin/clang" \
    AR="${RUST_BUILD_DIR}/rust/build/${HOST_TRIPLE}/llvm/build/bin/llvm-ar" \
    RANLIB="${RUST_BUILD_DIR}/rust/build/${HOST_TRIPLE}/llvm/build/bin/llvm-ranlib" \
        "${REPOS_DIR}/solana-newlib/newlib/configure" \
        --target=sbf-solana-solana \
        --host=sbf-solana \
        --build="x86_64-unknown-linux-gnu" \
        --prefix="${NEWLIB_INSTALL_DIR}"

    make -j$(nproc)
    make install

    local folder_name=""
    if [[ "$version" != "v0" ]]; then
        folder_name="$version"
    fi

    mkdir -p "${DEPLOY_DIR}/llvm/lib/sbpf${folder_name}"
    mkdir -p "${DEPLOY_DIR}/llvm/sbpf${folder_name}"
    cp -R "${NEWLIB_INSTALL_DIR}/sbf-solana/lib/lib"*.a "${DEPLOY_DIR}/llvm/lib/sbpf${folder_name}/" 2>/dev/null || true
    cp -R "${NEWLIB_INSTALL_DIR}/sbf-solana/include" "${DEPLOY_DIR}/llvm/sbpf${folder_name}/" 2>/dev/null || true
}

build_newlib() {
    for version in v0 v2; do
        build_newlib_version "$version"
    done
}

build_cargo
build_rust
copy_llvm
build_newlib

echo "✅ platform-tools installed"
