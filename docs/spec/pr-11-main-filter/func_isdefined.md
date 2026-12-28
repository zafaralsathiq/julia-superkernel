# Function: `Base.isdefined`

## Upstream Source
- Julia Base `isdefined(mod, name)` checks whether a binding is initialized before reading it.

## Contract in `JInspect.jl`
- `_should_skip` and `_resolve_path` guard every `getfield` with `isdefined` so uninitialized bindings never raise `UndefVarError`.
