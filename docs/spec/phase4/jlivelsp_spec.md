# Spec: `JLiveLSP.jl` (Live Session Completions & Keystroke AST Diagnostics)

## Upstream Sources
- `AGENTS.md` §2 (Layer 1 brick isolation), §3 (Two-tier diagnostics: keystroke `< 50 ms` via `Base.JuliaSyntax` + `jcheck` AST rules on `:interactive`; static LSP delegated to `JETLS.jl`), §5 (Phase 4 hard exit gate)
- `specs/STYLE_BLOOD_JULIA.md` (concrete `@strict_struct`, `Union{Ok{T,E},Err{T,E}}`, single outer exception adapter, zero silent `catch`)

## Dependencies
- `StrictCore.jl` (local dev)
- `Tables.jl` (minimal leaf library)
- `Base.JuliaSyntax` (built into Julia 1.12; not an external `Project.toml` dep)
- **Never** depends on `JWire.jl`, `JInspect.jl`, `JTableView.jl`, `JPlotSink.jl`, or `JDap.jl`.

## Contract
- `LspError` (`@strict_struct`): `code::Symbol`, `message::String`.
- `CompletionItem` (`@strict_struct`): `label::String`, `kind::String` (`"variable"`, `"function"`, `"type"`, `"module"`, `"property"`, `"column"`), `detail::String`.
- `LiveDiagnostic` (`@strict_struct`): `code::String`, `severity::String` (`"error"` or `"warning"`), `line::Int64`, `column::Int64`, `message::String`.
- `try_lsp(f, ::Type{T}, code::Symbol)` — single outer exception adapter returning concrete `Union{Ok{T,LspError},Err{T,LspError}}` (no untyped `::Result`, no silent `catch`).
- `complete_symbols(mod::Module, prefix::AbstractString = "")` — returns matching live bindings in `mod` (excluding `#`/`_`-prefixed compiler/private names). If `prefix` contains `.` (e.g. `"tbl.co"`), resolves the receiver binding safely and completes `propertynames` plus `Tables.jl` column names when `Tables.istable(obj)`.
- `complete_table_columns(tbl, prefix::AbstractString = "")` — returns `Union{Ok{Vector{CompletionItem},LspError},Err{Vector{CompletionItem},LspError}}` using `Tables.schema`/`Tables.columnnames` via `try_lsp`.
- `check_keystroke(source::AbstractString; strict_all::Bool = false)` — single-pass `Base.JuliaSyntax` walk returning `Vector{LiveDiagnostic}` checking `parse_error`, `silent_catch`, `untyped_result`, `bare_struct` (warning outside `@strict_module`, error inside `@strict_module` or under `strict_all`), and `forbidden_call` (inside `@strict_module` or under `strict_all`).
- `to_completion_dict(item)` and `to_diagnostic_dict(d)` — LSP-shaped dictionaries (`Diagnostic.severity`: `1` for error, `2` for warning; 0-based `range.start.line` / `character`).

## Hard Exit Gate
- Keystroke diagnostics (`check_keystroke`) on a 200-line Julia buffer finish in **< 50 ms** (warmed).
- Live `Main` and `Tables.jl` column completions pass unit tests including hostile `Tables.jl` rejection and `propertynames` completion.
- `jcheck packages/JLiveLSP.jl` exits `0` with `0` errors and `0` `bare_struct` warnings.
