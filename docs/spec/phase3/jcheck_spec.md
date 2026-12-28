# Spec: `apps/jcheck` (Blood-Style AST Purity, Dependency & FFI Gate)

## Upstream Sources
- `docs/raw/blood/guide/effects.md` L11–L24 (`needs`/`provide`), L47 (`SilentCatch`/`EmptyCatchSwallow`)
- `docs/raw/blood/guide/ffi.md` L3 (`allow_ffi: true` gating for indirect/direct FFI dependencies)
- `specs/STYLE_BLOOD_JULIA.md` (`jcheck --format=json`, translation table)
- `AGENTS.md` §2 (Strict Dependency Rule), §3 (Blood-Style Safety Boundaries), §5 (Phase 3 hard exit gate: standalone `< 100 ms`, passes on Phase 1–2 bricks)

## Dependencies
- `StrictCore.jl` (local dev) + `Base.JuliaSyntax` (built into Julia 1.12; not an external `Project.toml` dep).
- Zero `JSON3`, zero `Pkg`, zero brick imports. JSON output uses a trim-safe escaping writer so `juliac --trim=safe --experimental --bundle` succeeds cleanly.

## CLI Contract
```text
jcheck [--format=text|json] [--allow-ffi] [--strict-ffi] [--strict-all] [--stdin] <path>...
```
- When `--stdin` is set, reads one path per line from `stdin` and emits one JSON report line per path (flushed immediately) until EOF, avoiding repeated cold runtime startup.
- Exit code `0`: zero `:error` diagnostics.
- Exit code `1`: one or more `:error` diagnostics (or CLI/IO error).
- `--format=json`: emits one JSON object matching Blood's machine-readable diagnostic shape:
  `{"ok":true|false,"files_scanned":N,"diagnostics":[{"code":"...","severity":"error|warning","file":"...","line":L,"message":"..."}]}`.

## Rules Checked (Single Pass Over `Base.JuliaSyntax.SyntaxNode` + TOML Text)
1. **Layer dependency rule (`brick_to_brick_import`)** — error:
   - Inside `packages/<Brick>/Project.toml` where `<Brick>` ∈ `{JWire.jl, JInspect.jl, JTableView.jl, JPlotSink.jl, JLiveLSP.jl, JDap.jl}`: must never depend on another Layer 1 brick.
   - Inside `packages/StrictCore.jl/Project.toml`: must have zero external dependencies (`strictcore_has_dep`).
   - Inside `apps/<App>/Project.toml` (Layer 2): may depend only on `StrictCore` and `JuliaSyntax` (`app_disallowed_dep`).
2. **Manifest/Project FFI gate (`ffi_dep_disallowed`)** — warning by default, error with `--strict-ffi`, skipped when `--allow-ffi`:
   - Flags `*_jll` or `Libdl` entries in `Manifest.toml` / `Project.toml` (grounded in `docs/raw/blood/guide/ffi.md` L3).
3. **Silent catch check (`silent_catch`)** — error:
   - Flags `catch` clauses whose body is empty or ends with a swallow/discard statement (`nothing`, `""`, `''`, `()`, or `_ = <expr>`) (grounded in `docs/raw/blood/guide/effects.md` L47).
4. **Untyped return check (`untyped_result`)** — error:
   - Flags bare `::Result` (or `::StrictCore.Result`) return type annotations on function signatures; concrete `Union{Ok{T,E},Err{T,E}}` is required.
5. **Bare struct check (`bare_struct`)** — warning outside `@strict_module`, error inside `@strict_module` or under `--strict-all`:
   - Flags `struct` / `mutable struct` declarations not wrapped in `@strict_struct` (or `StrictCore.@strict_struct`).
6. **Opt-in `@strict_module` capability & unsafe gate** (active inside `@strict_module` bodies, or every file under `--strict-all`; consumes the shared `StrictCore.FORBIDDEN_STRICT_*` tables):
   - `forbidden_call`: flags `eval`/`Core.eval`/`Base.eval`, `include`/`Core.include`/`Base.include`, `include_string`/`Core.include_string`/`Base.include_string`, `ccall`, `unsafe_load`, `unsafe_store!`, `unsafe_convert`, `unsafe_wrap`, `open`/`Base.open`, `run`/`Base.run`, `Dates.now`, `time`/`Base.time`, macros `@ccall`/`Base.@ccall`, and global `ENV`.
   - `parse_error`: flags `Base.JuliaSyntax` parse error nodes (always error).
   - Interactive `Main` console code outside `@strict_module` is never blocked (`AGENTS.md` §3).
   - Pure checker logic lives in `apps/jcheck/src/core.jl` (passes `--strict-all` with zero bypasses). The thin CLI shell in `apps/jcheck/src/jcheck.jl` handles `include("core.jl")`, `open("/dev/stdin", "r")` as a concrete `IOStream` for `juliac --trim=safe`, and `(@main)`.

## Hard Exit Gate
- `juliac --output-exe jcheck --trim=safe --experimental --bundle` succeeds cleanly.
- Standalone execution across all Phase 1–2 packages finishes in **< 100 ms** with **0 errors**.
- Unit tests cover every diagnostic code (`strictcore_has_dep`, `brick_to_brick_import`, `app_disallowed_dep`, `ffi_dep_disallowed` warning/error/`--allow-ffi`, `silent_catch`, `untyped_result`, `bare_struct`, `forbidden_call`, `parse_error`) and JSON output escaping.
