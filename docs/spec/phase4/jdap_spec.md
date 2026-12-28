# Spec: `JDap.jl` (In-Session DAP State & Breakpoint Registry)

## Upstream Sources
- `AGENTS.md` §2 (Layer 1 brick isolation), §3 (Blood-Style Safety Boundaries, concrete `@strict_struct`, typed `Union{Ok{T,E},Err{T,E}}`), §5 (Phase 4: `JDap.jl`)
- `specs/STYLE_BLOOD_JULIA.md` (concrete `@strict_struct`, single outer exception adapter, zero silent `catch`)

## Dependencies
- `StrictCore.jl` (local dev) only.
- **Never** depends on `JWire.jl`, `JInspect.jl`, `JTableView.jl`, `JPlotSink.jl`, or `JLiveLSP.jl`.
- Pure DAP state/protocol brick: transport/interpreter integration (`DebugAdapter.jl`) stays outside this brick so tests run offline in milliseconds with zero FFI dependencies.

## Contract
- `DapError` (`@strict_struct`): `code::Symbol`, `message::String`.
- `BreakpointSpec` (`@strict_struct`): `id::Int64`, `file::String`, `line::Int64`, `condition::String`, `verified::Bool`.
- `StackFrameSpec` (`@strict_struct`): `id::Int64`, `name::String`, `file::String`, `line::Int64`, `column::Int64`.
- `DapSession` (`mutable struct`): tracks `breakpoints::Dict{String,Vector{BreakpointSpec}}`, `frames::Vector{StackFrameSpec}`, `next_bp_id::Int64`, `next_frame_id::Int64`, `paused::Bool`, `stop_reason::String`.
- `try_dap(f, ::Type{T}, code::Symbol)` — single outer exception adapter returning concrete `Union{Ok{T,DapError},Err{T,DapError}}` (no untyped `::Result`, no silent `catch`).
- `set_breakpoints!(session, file, lines; conditions = String[])` — replaces breakpoints for `file`, validates `line >= 1` (returns `Err(DapError(:invalid_line, ...))` otherwise), returns `Union{Ok{Vector{BreakpointSpec},DapError},Err{Vector{BreakpointSpec},DapError}}`.
- `clear_breakpoints!(session, file)` / `list_breakpoints(session, file = "")`.
- `push_frame!` / `pop_frame!` / `current_frames` — manages the active stack frame list.
- `pause!(session, reason = "breakpoint")` / `continue!(session)` / `is_paused(session)`.
- `to_breakpoint_dict(bp)` and `to_stack_frame_dict(frame)` — DAP-shaped dictionaries.

## Hard Exit Gate
- `Pkg.test()` passes offline in `< 1s`.
- `jcheck packages/JDap.jl` exits `0` with `0` errors and `0` FFI warnings.
