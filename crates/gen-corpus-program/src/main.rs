use {
    clap::Parser,
    convert_case::{Case, Casing},
    std::{fs, path::PathBuf, process},
};

#[derive(Parser)]
#[command(name = "gen-corpus-program")]
#[command(about = "Generate a new corpus program from template")]
struct Args {
    /// Name of the program (e.g., hello_world or hello-world).
    program_name: String,

    /// Corpus tier (e.g., tier_0, tier_1, etc.).
    #[arg(long, default_value = "tier_0")]
    tier: String,
}

fn generate_cargo_toml(package_name: &str) -> String {
    format!(
        r#"[package]
name = "{}"
version = {{ workspace = true }}
edition = {{ workspace = true }}

[lib]
crate-type = ["cdylib"]

[dependencies]
pinocchio = {{ workspace = true }}
pinocchio-boilerplate = {{ workspace = true }}

[dev-dependencies]
mollusk-svm = {{ workspace = true }}
solana-account = "3.0"
solana-instruction = "3.0"
solana-pubkey = "3.0"
"#,
        package_name
    )
}

fn generate_lib_rs() -> &'static str {
    r#"#![cfg_attr(target_os = "none", no_std)]

pinocchio_boilerplate::pinocchio_program!();

use pinocchio::{account_info::AccountInfo, program_entrypoint, pubkey::Pubkey, ProgramResult};

program_entrypoint!(process_instruction);

fn process_instruction(
    _program_id: &Pubkey,
    _accounts: &[AccountInfo],
    _instruction_data: &[u8],
) -> ProgramResult {
    Ok(())
}
"#
}

fn generate_test(program_name_snake: &str, test_fn_name: &str) -> String {
    format!(
        r#"use {{
    mollusk_svm::{{result::Check, Mollusk}},
    solana_instruction::Instruction,
    solana_pubkey::Pubkey,
}};

#[test]
fn {}() {{
    let program_id = Pubkey::new_unique();
    let mollusk = Mollusk::new(&program_id, "{}");
    mollusk.process_and_validate_instruction(
        &Instruction::new_with_bytes(program_id, &[], vec![]),
        &[],
        &[Check::success()],
    );
}}
"#,
        test_fn_name, program_name_snake
    )
}

fn main() {
    let args = Args::parse();

    let program_name_snake = args.program_name.to_case(Case::Snake);
    let package_name_kebab = args.program_name.to_case(Case::Kebab);
    let test_fn_name = format!("test_{}", program_name_snake);
    let test_file_name = format!("{}.rs", test_fn_name);

    let repo_root = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .parent()
        .unwrap()
        .parent()
        .unwrap()
        .to_path_buf();
    let corpus_dir = repo_root.join("corpus").join(&args.tier);
    let program_dir = corpus_dir.join(&program_name_snake);
    let src_dir = program_dir.join("src");
    let tests_dir = program_dir.join("tests");

    if program_dir.exists() {
        eprintln!(
            "Error: Program directory already exists: {}",
            program_dir.display()
        );
        process::exit(1);
    }

    if let Err(e) = fs::create_dir_all(&corpus_dir) {
        eprintln!("Error creating corpus directory: {}", e);
        process::exit(1);
    }

    if let Err(e) = fs::create_dir_all(&src_dir) {
        eprintln!("Error creating src directory: {}", e);
        process::exit(1);
    }

    if let Err(e) = fs::create_dir_all(&tests_dir) {
        eprintln!("Error creating tests directory: {}", e);
        process::exit(1);
    }

    let cargo_toml_path = program_dir.join("Cargo.toml");
    let lib_rs_path = src_dir.join("lib.rs");
    let test_path = tests_dir.join(&test_file_name);

    if let Err(e) = fs::write(&cargo_toml_path, generate_cargo_toml(&package_name_kebab)) {
        eprintln!("Error writing Cargo.toml: {}", e);
        process::exit(1);
    }

    if let Err(e) = fs::write(&lib_rs_path, generate_lib_rs()) {
        eprintln!("Error writing lib.rs: {}", e);
        process::exit(1);
    }

    if let Err(e) = fs::write(
        &test_path,
        generate_test(&program_name_snake, &test_fn_name),
    ) {
        eprintln!("Error writing test file: {}", e);
        process::exit(1);
    }

    println!("✓ Generated new corpus program: {}", program_name_snake);
    println!("  Location: {}", program_dir.display());
    println!("  Name: {}", package_name_kebab);
}
