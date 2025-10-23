use {proc_macro::TokenStream, quote::quote};

#[proc_macro]
pub fn pinocchio_program(_input: TokenStream) -> TokenStream {
    let expanded = quote! {
        #[cfg(target_os = "none")]
        use pinocchio::{no_allocator, nostd_panic_handler};

        #[cfg(target_os = "none")]
        no_allocator!();

        #[cfg(target_os = "none")]
        nostd_panic_handler!();
    };

    TokenStream::from(expanded)
}
