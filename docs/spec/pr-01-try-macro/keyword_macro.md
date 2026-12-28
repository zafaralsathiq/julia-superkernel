# Keyword: `macro`

## Upstream Sources
- `docs/raw/pr-01-try-macro/julia_base_essentials.md` lines 397-399 (`## Keywords`) and lines 551-579 (`macro — Keyword`), from <https://docs.julialang.org/en/v1/base/base/#macro>
- `docs/raw/pr-01-try-macro/julia_metaprogramming.md` lines 416-475 (`## Macros`), from <https://docs.julialang.org/en/v1/manual/metaprogramming/#man-macros>

## Specification
`macro` defines a compile-time transformation mapping argument expressions to a returned `Expr` substituted directly at the call site without calling `eval`. Macros implicitly receive `__source__` and `__module__` and cannot take keyword arguments.

## Usage in `@try`
`StrictCore` defines `@try` using Julia's `macro` keyword so `@try ex` expands at compile time into a flat conditional block with a gensym'd temporary local, an `Ok` / `Err` branch, an early `return` on `Err`, and `r.value` on `Ok`. No runtime `eval` is called.

Because `try` is a reserved keyword (`julia_base_essentials.md` line 399), Julia parses `@try expr` as a `:macrocall` to `Symbol("@try")`. The definition uses `macro var"try"(ex)` if required by the parser, or `macro try(ex)` if accepted directly by Julia 1.12.
