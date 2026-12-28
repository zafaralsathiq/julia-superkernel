# Condition: `complete` / `incomplete` / `invalid`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 648-660 (`is_complete_reply`).

## Contract in `JuliaSuperKernel.jl`
- Empty/whitespace input returns `"complete"`.
- If `Meta.parseall` contains any `:incomplete` expression, returns `"incomplete"`.
- If `Meta.parseall` contains any `:error` expression (or raises `Meta.ParseError`), returns `"invalid"`.
- Otherwise returns `"complete"`.
