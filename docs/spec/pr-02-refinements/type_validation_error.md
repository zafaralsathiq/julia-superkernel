# Type: `ValidationError`

## Upstream Source
- Derived from `StrictCore.jl`'s typed `Result{T, E}` contract (`packages/StrictCore.jl/src/StrictCore.jl`) and the inner-constructor validation pattern in `docs/raw/pr-02-refinements/julia_constructors.md` lines 47-70.

## Specification
`ValidationError` is a concrete struct representing a failed refinement predicate during `@strict_struct` construction:

```julia
struct ValidationError
    field::Symbol
    message::String
end
```

## Contract
- Both fields are concrete (`Symbol` and `String`), preserving `isconcretetype(ValidationError) == true` and `juliac --trim=safe` compatibility.
- Returned wrapped in `Err{T, ValidationError}(ValidationError(field, message))` — never thrown during refinement checks.
- Callers can branch on `is_err(r)` and inspect `unwrap_err(r).field` without matching formatted error strings.
