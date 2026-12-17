# rust

`generic` plus the Rust toolchain.

## Contents

- Everything in `generic`.
- Rust (rustc, cargo), rustfmt, clippy, rust-analyzer and rust-src.
- cargo-audit and cargo-deny for dependency and license checks.
- Cargo home and caches in the workspace: `/sandbox/.cache/cargo`, exported by
  the login shell environment. `RUSTUP_HOME` stays at `/usr/local/rustup`.

## When to use it

Use `rust` for Rust development, review, dependency auditing and CI-style
tasks.
