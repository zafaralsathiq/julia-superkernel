# Condition: `Live` / `Sim` Capability Dispatch

## Upstream Source
- `docs/raw/pr-03-capabilities/julia_methods.md` lines 11-200 (`## Defining Methods`) and lines 457-629 (`## Design Patterns with Parametric Methods`), from <https://docs.julialang.org/en/v1/manual/methods/#Design-Patterns-with-Parametric-Methods>

## Specification
Julia selects the concrete method implementation at compile time when capability arguments have concrete types (`LiveClock`, `SimClock`, `LiveWire`, `SimWire`), eliminating runtime branching and enabling deterministic offline testing.

## Contract
- `now_ms(cap::LiveClock)::Int64` reads the OS wall clock via `round(Int64, time() * 1000)`.
- `now_ms(cap::SimClock)::Int64` returns `cap.timestamp_ms` with zero OS calls; `advance!(cap::SimClock, delta_ms::Int64)::Int64` increments it deterministically.
- `wire_send!(cap::SimWire, payload::String)::Union{Ok{Nothing,String},Err{Nothing,String}}` appends `payload` to `cap.sent` and returns `Ok{Nothing,String}(nothing)` with zero socket calls.
- `wire_recv!(cap::SimWire)::Union{Ok{String,Symbol},Err{String,Symbol}}` pops the first message from `cap.inbox` returning `Ok{String,Symbol}(msg)`, or `Err{String,Symbol}(:empty)` when empty.
- Existing `LiveFS`, `SimFS`, `LiveEnv`, `SimEnv` remain unchanged.
