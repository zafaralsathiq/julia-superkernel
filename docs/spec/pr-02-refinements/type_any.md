# Type: `Any`

## Upstream Source
- `docs/raw/pr-02-refinements/julia_types.md` line 113 (`## Abstract Types`) and line 217 (`## Composite Types`), from <https://docs.julialang.org/en/v1/manual/types/#man-abstract-types>

## Specification
`Any` is the top abstract type of which all objects are instances and all types are subtypes (line 113). Unannotated struct fields default to `Any` (line 217).

## Usage in `@strict_struct`
`@strict_struct` forbids both untyped fields and explicit `::Any` fields at macro-expansion time so struct layouts remain concrete for `JET.jl` type stability and `juliac --trim=safe`.
