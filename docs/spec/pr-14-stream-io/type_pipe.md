# Type: `Base.Pipe`

## Upstream Source
- Julia Base `Pipe()` creates a readable/writable byte pipe whose writer end must be closed via `close(Base.pipe_writer(pipe))` after execution completes so reader tasks reach EOF cleanly.

## Contract in `JuliaSuperKernel.jl`
- Always close both writers in `finally` and `wait` on both reader tasks before returning from `_execute_in_module`.
