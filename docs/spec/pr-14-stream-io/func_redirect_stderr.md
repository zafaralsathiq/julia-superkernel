# Function: `Base.redirect_stderr`

## Upstream Source
- Julia Base `redirect_stderr(f, stream)` temporarily binds `stderr` to `stream` for the dynamic extent of `f`.

## Contract in `JuliaSuperKernel.jl`
- `_execute_in_module` redirects `stderr` into its own `Pipe` drained concurrently with `name = "stderr"`.
