# Field: `indent`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 648-660 (`is_complete_reply`).

## Contract in `JuliaSuperKernel.jl` & `JWire.jl`
- When `status == "incomplete"`, `is_complete_reply` includes `"indent": "    "` (4 spaces) for block openers (`function`, `if`, `for`, `while`, `let`, `try`, `struct`, `module`, `begin`, `do`, `macro`, `quote`), or `""` when already closed/complete/invalid.
- Implemented via `compute_indent(code::AbstractString)::String` and returned alongside `status` from `check_code_complete_with_indent`.
