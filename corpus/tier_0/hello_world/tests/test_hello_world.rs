use {
    mollusk_svm::{result::Check, Mollusk},
    solana_instruction::Instruction,
    solana_pubkey::Pubkey,
};

#[test]
fn test_hello_world() {
    let program_id = Pubkey::new_unique();
    let mollusk = Mollusk::new(&program_id, "hello_world");
    mollusk.process_and_validate_instruction(
        &Instruction::new_with_bytes(program_id, &[], vec![]),
        &[],
        &[Check::success()],
    );
}
