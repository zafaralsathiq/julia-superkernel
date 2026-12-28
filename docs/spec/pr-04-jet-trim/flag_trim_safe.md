# Flag: `juliac --trim=safe`

## Upstream Source
- `docs/raw/pr-04-jet-trim/juliac_readme.md` lines 124, 141, 155, 207, from <https://github.com/JuliaLang/JuliaC.jl>

## Specification
`--trim=safe` enables dead-code trimming using closed-world type inference starting from `@main` (or `@ccallable`) entrypoints. Code that cannot be statically resolved fails compilation instead of silently pulling in dynamic dispatch.

## Usage in `StrictCore.jl` Gate
`scripts/check_strictcore_trim.sh` compiles `apps/trim_smoke` (which imports `StrictCore`) with `juliac --output-exe trim_smoke --trim=safe --experimental --bundle` and runs the resulting binary, verifying exit code `0`.
