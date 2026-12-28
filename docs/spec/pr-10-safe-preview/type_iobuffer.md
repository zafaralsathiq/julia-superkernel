# Type: `IOBuffer`

## Upstream Source
- Julia Base `IOBuffer` (`Base.IOBuffer(; maxsize=...)`) used to bound formatted output memory so huge collections cannot OOM the Variables pane.

## Contract in `JInspect.jl`
- `_safe_repr` writes into a bounded `IOBuffer(; maxsize = MAX_PREVIEW_BYTES)` (512 bytes) before truncating to `MAX_DISPLAY_CHARS` (120 chars).
