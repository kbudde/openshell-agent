# full

`generic` plus both compiler toolchains: Go and Rust.

## Contents

- Everything in `generic`, `go` and `rust`.
- Go caches in `/sandbox/.cache/go` and Cargo caches in
  `/sandbox/.cache/cargo`.

## When to use it

Use `full` when a task may touch Go and Rust code in the same sandbox, or when
you want one image with every supported toolchain.
