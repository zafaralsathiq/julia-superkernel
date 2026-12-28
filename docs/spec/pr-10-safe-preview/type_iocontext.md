# Type: `IOContext` (`:limit`, `:compact`)

## Upstream Source
- Julia Base `IOContext(io, :limit => true, :compact => true)` instructs `Base.show` methods to abbreviate large arrays, dicts, and nested values.

## Contract in `JInspect.jl`
- `_safe_repr` passes both `:limit => true` and `:compact => true` (plus `:displaysize => (1, MAX_DISPLAY_CHARS)`) so previews stay single-line and bounded.
