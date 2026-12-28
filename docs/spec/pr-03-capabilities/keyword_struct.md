# Keyword: `struct`

## Upstream Source
- `docs/raw/pr-02-refinements/julia_types.md` lines 201-217 (`## Composite Types`) and lines 286-290 (`## Mutable Composite Types`), from <https://docs.julialang.org/en/v1/manual/types/#Composite-Types>

## Specification
Concrete `struct` (and `mutable struct` for in-memory simulation state) types carry explicit field layouts and can be dispatched on statically.

## Usage in `StrictCore` Capabilities
- `LiveClock <: ClockCap` (zero-size OS clock marker)
- `SimClock <: ClockCap` (mutable deterministic clock holding `timestamp_ms::Int64`)
- `LiveWire <: WireCap` (zero-size live socket marker)
- `SimWire <: WireCap` (in-memory message buffer holding `sent::Vector{String}` and `inbox::Vector{String}`)
