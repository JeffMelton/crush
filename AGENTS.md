# Repository Guidelines

## Project Structure & Module Organization
- Workspace: see `Cargo.toml [workspace]` with `signature/`, `ordered_map/`, `test_finder/`.
- Binary crate: `src/` (entry: `src/main.rs`). Key modules: `src/builtins/`, `src/lang/`, `src/util/`.
- Tests: `tests/` contains `.crush` scripts and expected outputs (`.crush.output`) plus `tests/system.rs` harness.
- Docs and assets: `docs/`, `example_data/`. Packaging: `Dockerfile`, `crush.spec`, `build-rpm.md`.

## Build, Test, and Development Commands
- Build (debug): `cargo build` — runs `build.rs` (lalrpop + prost codegen).
- Build (release): `cargo build --release`.
- Run locally: `cargo run -- -h` (see CLI flags in `main.rs`).
- Tests: `cargo test` — executes `.crush` script tests via `test_finder!()` in `tests/system.rs`.
- Format: `cargo fmt` (enforced in history; prefer `cargo fmt --all --check` in CI/PRs).
- Lint (optional): `cargo clippy --all-targets --all-features -D warnings`.
- Docker (optional): `docker build -t crush .`.

## Coding Style & Naming Conventions
- Rust edition: 2024; use standard rustfmt (4‑space indent, max line width per default).
- Naming: `snake_case` for functions/modules, `CamelCase` for types, `SCREAMING_SNAKE_CASE` for consts.
- Keep modules focused; place built-ins under `src/builtins/` and language/runtime code under `src/lang/`.

## Testing Guidelines
- Add integration tests by pairing `tests/foo.crush` with `tests/foo.crush.output` (exact stdout match).
- Ensure the binary builds before running tests; `cargo test` handles this automatically.
- Prefer small, composable scripts; include comments for intent at top of `.crush` files.

## Commit & Pull Request Guidelines
- Commits: concise, imperative subject (e.g., “Fix closure argument parsing”). No strict Conventional Commits required.
- PRs: describe motivation, approach, and testing; link issues; include platform notes if OS‑specific.
- Required checks before opening PR: `cargo fmt --all --check` and `cargo test` (and `clippy` if available).

## Security & Configuration Tips
- Build tooling: requires `protoc` (prost) and lalrpop; see README for OS package prerequisites.
- Locale: tests and formatting may be locale‑sensitive (`LANG` is read in `main.rs`); use a consistent locale when comparing output.

## Additional Environment Notes
- Builds succeed locally and via the `arch.Containerfile` workflow.
- Prebuilt/working binaries for entering the shell exist at `src/release/crush` and `src/debug/crush`.
- `podman` is available on this system; feel free to use it as a drop‑in replacement for Docker for local container builds and runs.
- If convenient, you may add a `crush.Containerfile` for isolated evaluation/reproduction of issues.

---

Build triage and step-by-step plan (2025-09-15)

Errors seen on `cargo build`:
1) src/builtins/host.rs (linux::threads)
- uid_t not found; unresolved `unistd`; `deref` on &sysinfo::Uid; wrong `Threads` symbol referenced.

2) src/builtins/dbus.rs
- Argument::new needs &Source (Location passed)
- `?` used on Option (queue.pop, iter.recurse Array/Variant/Struct)
- `?` inside bool-closure (filter with p.to_str()?)

Plan (atomic, validate after each):
1. host/linux threads
- Use same user lookup as procs: `proc.user_id().and_then(|i| users.get(i))`; remove uid_t/unistd/Deref usage.
- In `declare()`, call `linux::Threads::declare(host)?` under cfg(linux) (macOS analog exists).
- Commit: "host/linux: fix threads user lookup and module path"

2. dbus Argument::new
- Create a dummy `Source` (`Source::new(SourceType::Input, "".into())`) and pass `&Source` to `Argument::new` for synthetic args.
- Commit: "dbus: pass a Source to Argument::new"

3. dbus Option `?` and closure `?`
- `queue.pop()?` -> `.ok_or("Empty queue")?`.
- `iter.recurse(...)` -> `.ok_or("Unexpected DBus message structure")?`.
- In `filter_object`, precompute `let s = p.to_str().ok_or("Invalid unicode path")?;` then compare without `?` inside closure.
- Commit: "dbus: fix Option handling and closure error propagation"

4. Sanity
- Re-run `cargo build`; then `cargo test`. Iterate similarly if new compile errors surface.

Later cleanup: address systemd deprecations, ordered_map lifetime warnings, and unused imports.
