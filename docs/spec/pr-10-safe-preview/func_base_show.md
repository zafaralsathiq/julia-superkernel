# Function: `Base.show`

## Upstream Source
- Julia Base `Base.show(io::IO, x)` formats values for display. User-defined types may overload `Base.show` arbitrarily, including throwing exceptions or writing megabytes.

## Contract in `JInspect.jl`
- `JInspect` invokes `show(ctx, val)` only through its single `try_inspect` boundary adapter returning typed `Result` or explicit fallback text.
