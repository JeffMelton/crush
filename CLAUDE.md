# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Crush is a command line shell that is also a modern programming language. It combines traditional shell features with type safety, closures, lexical scoping, and structured data processing through table-based pipelines.

## Build, Test & Development Commands

- **Build (debug)**: `cargo build` — also runs `build.rs` (lalrpop + prost codegen)
- **Build (release)**: `cargo build --release` 
- **Run locally**: `cargo run -- -h` (see CLI flags in `src/main.rs`)
- **Tests**: `cargo test` — executes `.crush` script tests via `test_finder!()` in `tests/system.rs`
- **Format**: `cargo fmt` (use `cargo fmt --all --check` for CI/validation)
- **Lint**: `cargo clippy --all-targets --all-features -D warnings`
- **Install locally**: `cargo install --path .`

## Architecture & Code Structure

### Workspace Organization
- **Main binary**: `src/` with entry point `src/main.rs`
- **Workspace members**: `signature/`, `ordered_map/`, `test_finder/` (see `Cargo.toml`)
- **Core modules**:
  - `src/builtins/` — built-in commands organized by domain (fs, io, stream, types, etc.)
  - `src/lang/` — language implementation (parser, AST, execution, data types)
  - `src/util/` — utilities

### Key Components
- **Parser**: Uses lalrpop for grammar generation (`build.rs` handles codegen)
- **Type system**: Rich type system with tables, structs, closures
- **Command system**: Commands use signature macros for argument parsing and help generation
- **Data flow**: Table-based pipelines instead of byte streams

### Command Implementation Pattern
Commands are Rust functions taking `CommandContext` and returning `CrushResult<()>`. Use signature macros for argument parsing:

```rust
#[signature(command_name, short="Description")]
pub struct CommandName {
    #[unnamed()]
    #[description("argument description")]
    arg: Type,
}
```

### Testing
- Tests are `.crush` script files in `tests/` directory
- Each test has corresponding `.crush.output` file with expected output  
- Test runner in `tests/system.rs` uses `test_finder!()` macro
- Tests execute the built binary: `./target/debug/crush test_file.crush`

## Required Development Checks
Before opening PRs, run:
- `cargo fmt --all --check`
- `cargo test`
- `cargo clippy` (if available)

## Configuration & Runtime
- CLI modes: interactive (default), file execution, pup serialization (`--pup`)
- Configuration documented in `docs/config.md`
- Language syntax documented in `docs/syntax.md`