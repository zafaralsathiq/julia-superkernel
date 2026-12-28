# Keyword: `abstract type`

## Upstream Source
- `docs/raw/pr-02-refinements/julia_types.md` lines 98-126 (`## Abstract Types`), from <https://docs.julialang.org/en/v1/manual/types/#man-abstract-types>

## Specification
`abstract type` introduces a node in Julia's type hierarchy that cannot be instantiated directly but serves as a supertype for concrete types.

## Usage in `StrictCore` Capabilities
`ClockCap <: AbstractCapability` and `WireCap <: AbstractCapability` define the capability boundaries injected into pure/strict code so functions declare their required side effects in their type signatures.
