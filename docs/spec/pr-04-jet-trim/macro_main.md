# Macro: `@main`

## Upstream Source
- `docs/raw/pr-04-jet-trim/juliac_readme.md` lines 132 and 159, from <https://github.com/JuliaLang/JuliaC.jl>

## Specification
Defining `function (@main)(args::Vector{String})::Cint` declares the executable entrypoint for `juliac` and `Pkg.Apps`.

## Usage in `StrictCore.jl` Gate
`apps/trim_smoke/src/trim_smoke.jl` defines `@main` exercising `StrictCore` (`Ok`, `Err`, `@try`, `SimClock`, `SimWire`, `@strict_struct` with `@check`) and returns `Cint(0)` on success.
