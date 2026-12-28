# Keyword: `struct`

## Upstream Source
- `docs/raw/pr-02-refinements/julia_types.md` lines 201-217 (`## Composite Types`) and lines 286-290 (`## Mutable Composite Types`), from <https://docs.julialang.org/en/v1/manual/types/#Composite-Types>

## Specification
`struct` declares an immutable composite type with named fields; `mutable struct` declares a mutable one. Fields without type annotations default to `Any` (line 217).

## Usage in `@strict_struct`
`@strict_struct` accepts only `struct` / `mutable struct` expressions (`ex.head === :struct`). Every field must carry an explicit concrete type annotation. Fields may optionally include a refinement predicate in a `where` check expression or inline `check` block passed to `@strict_struct` (for example `@strict_struct struct Port number::Int64; (1 <= number <= 65535) end` or predicate expressions via `field::T where pred` / `check` lines).
