REPO_ROOT      := $(shell pwd)
TOOLCHAINS_DIR := $(REPO_ROOT)/toolchains

# Aya BPF linker configuration
ABL_DIR      ?= $(TOOLCHAINS_DIR)/aya-bpf-linker
ABL_LINKER   := $(ABL_DIR)/target/release/bpf-linker
ABL_OUT_DIR  := $(REPO_ROOT)/corpus/target/deploy/aya
ABL_TARGET   := bpfel-unknown-none

# Blueshift SBPF linker configuration
BS_DIR      ?= $(TOOLCHAINS_DIR)/blueshift-sbpf-linker
BS_LINKER   := $(BS_DIR)/target/release/sbpf-linker
BS_OUT_DIR  := $(REPO_ROOT)/corpus/target/deploy/bs
BS_TARGET   := bpfel-unknown-none

# Platform-tools configuration
PT_DIR                ?= $(TOOLCHAINS_DIR)/platform-tools
PT_DIR_TARGET         := $(PT_DIR)/target
PT_DIR_TARGET_DEPLOY  := $(PT_DIR_TARGET)/deploy
PT_CARGO              := $(PT_DIR_TARGET_DEPLOY)/rust/bin/cargo
PT_CLANG              := $(PT_DIR_TARGET_DEPLOY)/llvm/bin/clang
PT_LLD                := $(PT_DIR_TARGET_DEPLOY)/llvm/bin/ld.lld
PT_LLVM_AR            := $(PT_DIR_TARGET_DEPLOY)/llvm/bin/llvm-ar
PT_LLVM_OBJCOPY       := $(PT_DIR_TARGET_DEPLOY)/llvm/bin/llvm-objcopy
PT_LLVM_OBJDUMP       := $(PT_DIR_TARGET_DEPLOY)/llvm/bin/llvm-objdump
PT_LLVM_READELF       := $(PT_DIR_TARGET_DEPLOY)/llvm/bin/llvm-readelf
PT_RUSTC              := $(PT_DIR_TARGET_DEPLOY)/rust/bin/rustc
PT_OUT_DIR            := $(REPO_ROOT)/corpus/target/deploy/pt
PT_RUSTFLAGS          := -C opt-level=z \
                         -C lto=fat \
                         -C embed-bitcode=yes \
                         -C overflow-checks=yes \
                         -C codegen-units=1 \
                         -C target-cpu=$(subst sbpf,,$(subst -solana-solana,,$(PT_TARGET)))
PT_TARGET             := sbpfv2-solana-solana

# Pinocchio dependency configuration
PINOCCHIO_DIR  ?= $(TOOLCHAINS_DIR)/upstream-pinocchio-escrow
PINOCCHIO_LINK := $(REPO_ROOT)/pinocchio


# == Aya BPF Linker


install-abl:
	@./scripts/install-toolchain.sh aya-bpf-linker aya-bpf-linker $(ABL_DIR)

check-abl:
	@./scripts/check-toolchain.sh aya-bpf-linker bpf-linker

clean-abl:
	@rm -rf $(ABL_DIR)/target

update-abl:
	@./scripts/install-toolchain.sh --update $(ABL_DIR)


# == Blueshift SBPF Linker


install-bs:
	@./scripts/install-toolchain.sh blueshift-sbpf-linker blueshift-sbpf-linker $(BS_DIR)

check-bs:
	@./scripts/check-toolchain.sh blueshift-sbpf-linker sbpf-linker

clean-bs:
	@rm -rf $(BS_DIR)/target

update-bs:
	@./scripts/install-toolchain.sh --update $(BS_DIR)


# == Platform-Tools


install-pt:
	@./scripts/install-platform-tools.sh $(PT_DIR)

check-pt:
	@./scripts/check-platform-tools.sh $(PT_DIR)

clean-pt:
	@rm -rf $(PT_DIR_TARGET)

update-pt:
	@./scripts/install-platform-tools.sh --update $(PT_DIR)


# == Pinocchio


install-pinocchio:
	@./scripts/install-pinocchio.sh $(PINOCCHIO_DIR)

check-pinocchio:
	@./scripts/check-pinocchio.sh $(PINOCCHIO_DIR) $(PINOCCHIO_LINK)

clean-pinocchio:
	@rm -rf $(PINOCCHIO_LINK)

update-pinocchio:
	@./scripts/install-pinocchio.sh --update $(PINOCCHIO_DIR)


# == Corpus Programs


build-aya: check-abl
	@mkdir -p $(ABL_OUT_DIR)
	@CARGO_TARGET_BPFEL_UNKNOWN_NONE_LINKER="$(ABL_LINKER)" \
	cargo +nightly build \
		--manifest-path corpus/Cargo.toml \
		--workspace \
		--release \
		--target $(ABL_TARGET) \
		-Z build-std=core,alloc
	@for elf in corpus/target/$(ABL_TARGET)/release/*.so; do \
		[ -f "$$elf" ] || continue; \
		name=$$(basename "$$elf" | sed 's/^lib//'); \
		cp "$$elf" "$(ABL_OUT_DIR)/$$name"; \
	done

build-bs: check-bs
	@mkdir -p $(BS_OUT_DIR)
	@CARGO_TARGET_BPFEL_UNKNOWN_NONE_LINKER="$(BS_LINKER)" \
	cargo +nightly build \
		--manifest-path corpus/Cargo.toml \
		--workspace \
		--release \
		--target $(BS_TARGET) \
		-Z build-std=core,alloc
	@for elf in corpus/target/$(BS_TARGET)/release/*.so; do \
		[ -f "$$elf" ] || continue; \
		name=$$(basename "$$elf" | sed 's/^lib//'); \
		cp "$$elf" "$(BS_OUT_DIR)/$$name"; \
	done

build-pt: check-pt
	@mkdir -p $(PT_OUT_DIR)
	@AR="$(PT_LLVM_AR)" \
	CARGO="$(PT_CARGO)" \
	CC="$(PT_CLANG)" \
	LD="$(PT_LLD)" \
	PATH="$(PT_DIR_TARGET_DEPLOY)/llvm/bin:$(PT_DIR_TARGET_DEPLOY)/rust/bin:$$PATH" \
	RUSTC="$(PT_RUSTC)" \
	RUSTFLAGS="$(PT_RUSTFLAGS)" \
	$(PT_CARGO) build \
		--manifest-path corpus/Cargo.toml \
		--workspace \
		--release \
		--target $(PT_TARGET)
	@for elf in corpus/target/$(PT_TARGET)/release/*.so; do \
		[ -f "$$elf" ] && cp "$$elf" $(PT_OUT_DIR)/; \
	done

test-aya: build-aya
	@SBF_OUT_DIR=$(ABL_OUT_DIR) cargo test --manifest-path corpus/Cargo.toml --workspace -- --nocapture

test-bs: build-bs
	@SBF_OUT_DIR=$(BS_OUT_DIR) cargo test --manifest-path corpus/Cargo.toml --workspace -- --nocapture

test-pt: build-pt
	@SBF_OUT_DIR=$(PT_OUT_DIR) cargo test --manifest-path corpus/Cargo.toml --workspace -- --nocapture

clean:
	@cargo clean --manifest-path crates/Cargo.toml
	@cargo clean --manifest-path corpus/Cargo.toml

gen-corpus-program:
	@cargo run --manifest-path crates/Cargo.toml --package gen-corpus-program -- $(PROGRAM_NAME) $(if $(TIER),--tier $(TIER),)
