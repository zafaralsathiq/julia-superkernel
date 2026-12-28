# Function: `Base.esc`

## Upstream Sources
- `docs/raw/pr-01-try-macro/julia_base_essentials.md` lines 5108-5117 (`Base.esc — Function`), from <https://docs.julialang.org/en/v1/base/base/#Base.esc>
- `docs/raw/pr-01-try-macro/julia_metaprogramming.md` lines 693-707 (`### Hygiene`), from <https://docs.julialang.org/en/v1/manual/metaprogramming/#Hygiene>

## Specification
`esc(e)` is valid only inside an `Expr` returned from a macro. It prevents the macro hygiene pass from renaming variables inside `e` or resolving them in the macro definition module. Instead, `e` is pasted verbatim and resolved in the macro call site's environment.

## Usage in `@try`
Only the user-supplied expression argument `ex` is wrapped with `esc(ex)`:

```julia
local $tmp = $(esc(ex))
```

All macro-owned bindings (`Result`, `Ok`, `Err`, `is_ok`, and the temporary variable) stay unescaped so `Result`/`Ok`/`Err` resolve inside `StrictCore` even if the caller shadows those names locally, while user identifiers inside `ex` resolve in the caller's scope.
