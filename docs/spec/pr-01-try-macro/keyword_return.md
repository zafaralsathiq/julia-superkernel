# Keyword: `return`

## Upstream Source
- `docs/raw/pr-01-try-macro/julia_base_essentials.md` lines 583-619 (`return — Keyword`), from <https://docs.julialang.org/en/v1/base/base/#return>

## Specification
`return x` exits the enclosing function early and passes `x` to its caller. Inside a `do` block or closure, `return` exits only the inner anonymous function, not the outer function (lines 598-617). At top level, `return` exits the current top-level expression early (line 619).

## Usage in `@try`
When the evaluated expression yields an `Err`, `@try` executes `return Err(r.error)` (or returns the `Err` value directly if already compatible) directly inside the caller's function body without wrapping the user expression in a closure.

Known boundary: calling `@try` inside a `do` block or anonymous function returns from that inner function only, matching Julia's `return` semantics.
