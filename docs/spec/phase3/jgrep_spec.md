# Spec: `apps/jgrep` (Julia AST-Aware Code Search CLI)

## Upstream Sources
- `AGENTS.md` §2 (Layer 2: `StrictCore.jl` + `JuliaSyntax.jl` only), §5 (Phase 3 hard exit gate: standalone `< 100 ms`, skip `jfd`/`jjq` until post-v1.0)
- `specs/STYLE_BLOOD_JULIA.md` (concrete `@strict_struct`, `Union{Ok{T,E},Err{T,E}}`, zero silent `catch`)

## Dependencies
- `StrictCore.jl` (local dev) + `Base.JuliaSyntax` (Julia 1.12 Base).
- Zero `JSON3`, zero `Pkg`, zero brick imports.

## CLI Contract
```text
jgrep [--kind=<ast_kind>] [--format=text|json] <pattern> <path>...
```
- `<ast_kind>` (optional, default `any`):
  - `any`: matches identifier, call target, function name, struct name, macro name, or string literal containing `<pattern>`.
  - `fn` / `function`: matches `function` definitions whose name contains `<pattern>`.
  - `struct`: matches `struct` / `mutable struct` definitions whose name contains `<pattern>`.
  - `macro`: matches `macro` definitions whose name contains `<pattern>`.
  - `call`: matches `call` / `macrocall` head names containing `<pattern>`.
  - `import`: matches `import` / `using` module names containing `<pattern>`.
- `--format=text` (default): `<file>:<line>:<kind>:<text>`.
- `--format=json`: `{"matches":[{"file":"...","line":L,"kind":"...","text":"..."}],"files_scanned":N}`.
- Skips comments and non-matching AST nodes (eliminating regex false positives inside comments or unrelated strings).
- Exit code `0`: one or more matches found (or `0` when scanning succeeds? Standard grep convention: `0` if match found, `1` if no matches, `2` on usage/IO error).

## Hard Exit Gate
- `juliac --output-exe jgrep --trim=safe --experimental --bundle` succeeds cleanly.
- Standalone execution searching across `packages/` finishes in **< 100 ms**.
- Unit tests verify AST kind filtering, comment skipping, exact line numbers, JSON escaping, and exit codes.
