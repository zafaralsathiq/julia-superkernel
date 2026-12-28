# Function: `Base.gensym`

## Upstream Sources
- `docs/raw/pr-01-try-macro/julia_base_essentials.md` lines 5486-5496 (`Base.gensym — Function`), from <https://docs.julialang.org/en/v1/base/base/#Base.gensym>
- `docs/raw/pr-01-try-macro/julia_metaprogramming.md` lines 680-683 (`### Hygiene`), from <https://docs.julialang.org/en/v1/manual/metaprogramming/#Hygiene>

## Specification
`gensym([tag])` generates a unique `Symbol` guaranteed not to conflict with other variable names in the same module. Julia's macro expander automatically renames `local` variables introduced in a macro quote using `gensym`.

## Usage in `@try`
`@try` creates an explicit unique local via `res = gensym(:try_result)` (or relies on hygienic `local res`) and binds the evaluated result to it exactly once so `ex` is never evaluated twice. Calling `@try` with shadowed locals such as `res`, `r`, `val`, `ok`, `err`, `Ok`, `Err`, or `is_ok` in the caller must not clash with the macro's temporary or helper bindings.
