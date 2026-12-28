# Function: `Base.redirect_stdout`

## Upstream Source
- Julia Base `redirect_stdout(f, stream)` temporarily binds `stdout` to `stream` for the dynamic extent of `f`.

## Contract in `JuliaSuperKernel.jl`
- `_execute_in_module` redirects `stdout` into a live `Pipe` drained concurrently by an async reader task so output streams during execution instead of waiting until exit.
