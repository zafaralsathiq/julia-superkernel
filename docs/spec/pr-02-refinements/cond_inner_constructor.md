# Condition: Inner Constructor & Refinement Validation

## Upstream Source
- `docs/raw/pr-02-refinements/julia_constructors.md` lines 47-70 (`## Inner Constructor Methods`), from <https://docs.julialang.org/en/v1/manual/constructors/#man-inner-constructor-methods>

## Specification
An inner constructor method defined inside a `struct` body overrides the default constructor and can enforce invariants before calling `new(...)`.

## Usage in `@strict_struct`
When a `@strict_struct` includes one or more refinement predicates (`@assert`/boolean expressions inside the struct body or `field::T where pred` syntax):
- `@strict_struct` generates a **private** inner constructor / `new` path that stays unthrown only via the validating factory `make_strict(T, args...)` (or `T(args...)` returning `Result{T, ValidationError}`!).
- Per PR #2 merge gate: **invalid field values return `Err(ValidationError)` instead of throwing**, and **abstract/`Any` fields fail at macro-expansion**.
- Structs *without* refinement predicates keep their normal direct constructor `T(args...)` unchanged so existing callers (`SamplePacket(1, "hello", true)`) continue to work with zero friction.
- Structs *with* refinement predicates return `Ok{T, ValidationError}(new(...))` when all predicates pass, and `Err{T, ValidationError}(ValidationError(field, message))` on the first failing predicate.
