# Function: `Base.getfield`

## Upstream Source
- Julia Base `getfield(mod, name)` reads a binding's value directly without invoking custom `getproperty` hooks on modules or structs.

## Contract in `JInspect.jl`
- `collect_variables` wraps `getfield` + `summarize_value` through `try_inspect(:binding_error)` (no silent `catch` block).
- `inspect_path` fetches children lazily for `AbstractDict`, `NamedTuple`, `AbstractArray`/`Tuple`, and composite `struct`s using `getfield` and `isdefined`.
