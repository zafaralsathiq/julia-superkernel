# Spec: `JPlotSink.jl` (`positron.plot`)

## Upstream Sources
- `positron-julia/julia/Positron/src/plots.jl` (MIME plot capture via Julia's display stack)
- `specs/STYLE_BLOOD_JULIA.md` (concrete `@strict_struct`, `Union{Ok{T,E},Err{T,E}}`, zero silent `catch`, Layer 1 isolation)

## Dependencies
- `StrictCore.jl` (local dev) + stdlib `Base64` only.
- **Never** depends on `JWire.jl`, `JInspect.jl`, or `JTableView.jl`.

## Contract
- `PlotError` (`@strict_struct`): `code::Symbol`, `message::String`.
- `PlotPayload` (`@strict_struct`): `id::String`, `mime::String`, `data::String` (base64 for PNG, UTF-8 for SVG/HTML), `width::Int64`, `height::Int64`.
- `PlotSink <: AbstractDisplay`: captures the richest supported MIME (`image/svg+xml`, `image/png`, `text/html`) using a single `try_plot` boundary adapter returning typed `Union{Ok{T,PlotError},Err{T,PlotError}}` (no silent `catch`, no untyped `::Result`).
- `drain_plots!(sink)` returns and clears queued `PlotPayload`s cleanly for `positron.plot` delivery; `plot_count(sink)` returns the queue length.
- `to_plot_result_dict(p)` serializes a Positron `PlotResult` dictionary with base64-encoded `data` (including SVG/HTML), `mime_type`, and `settings => nothing`.
