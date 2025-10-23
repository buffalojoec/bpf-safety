# BPF Safety Conformance Suite

Corpus-based differential testing environment for SBPF.

This workspace tests for compatibility between toolchains across two relationships:
* Anza's [`platform-tools`]() and Blueshift's [`sbpf-linker`]()
* Anza's [`platform-tools`]() and upstream [LLVM](), via Aya's [`bpf-linker`]()

## Setup

```
bpf-safety/
├── .cargo/                       Target-specific build configs
├── corpus/                       Test program corpus organized by tier
│   └── tier_0/
├── scripts/
├── toolchains/                   Symlinks to toolchain source repositories
│   ├── aya-bpf-linker/           Aya's BPF linker for upstream eBPF
│   ├── blueshift-sbpf-linker/    Blueshift's SBPF linker for upstream eBPF
│   └── platform-tools/           Anza's custom Rust/LLVM/Cargo toolchain
└── target/
```

## Sourced Repositories

The specified toolchains are built from source (with the exception of upstream LLVM). Their versions can be configured in `tags.yml`.
