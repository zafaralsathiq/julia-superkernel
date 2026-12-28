# Condition: `Base` / `Core` / `Main` / Gensym Exclusions

## Upstream Source
- `specs/STYLE_BLOOD_JULIA.md` (clean user-facing surface; no noisy internal compiler bindings).

## Contract in `JInspect.jl`
- `_should_skip` excludes `Base`, `Core`, `Main`, `ans`, `err`, `eval`, `include`, any `Module`, any symbol starting with `#` (gensyms / compiler internals), and any symbol starting with `_` (private bindings).
- `inspect_path` returns concrete `Union{Ok{InspectedSnapshot,InspectError},Err{InspectedSnapshot,InspectError}}`.
- Note: array child labels `"[i]"` can also be drilled into via `_resolve_path(["arr", "[1]"])` or `_resolve_path(["arr", "1"])`.
