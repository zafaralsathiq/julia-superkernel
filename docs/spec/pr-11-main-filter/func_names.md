# Function: `Base.names`

## Upstream Source
- Julia Base `names(mod; all = true, imported = false)` lists all bindings defined directly inside `mod` (including non-exported user variables in `Main`).

## Contract in `JInspect.jl`
- `collect_variables` sorts the result of `names(mod; all = true, imported = false)` so variable ordering is deterministic across runs.
