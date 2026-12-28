# Condition: Flush / Chunk Interval

## Upstream Source
- `specs/STYLE_BLOOD_JULIA.md` (bounded, responsive streaming with deterministic cleanup).

## Contract in `JuliaSuperKernel.jl`
- `_drain_pipe!(pipe, name, emit_stream)` reads available bytes via `readavailable(pipe)` in a loop until `eof(pipe)`, emitting each non-empty UTF-8 chunk immediately with no end-of-execution buffering.
