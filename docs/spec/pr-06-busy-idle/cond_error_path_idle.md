# Condition: Guaranteed `idle` on Error / `Err`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` line 1390 (`### Kernel status`).
- `specs/STYLE_BLOOD_JULIA.md` (no silent catch; concrete `Union{Ok{T,E},Err{T,E}}` return type).

## Specification
If a request handler throws an exception or returns `Err`, the kernel must never stay stuck in `busy`. `idle` must still emit after `busy`, and the failure must be returned as a typed `Err{Bool,WireError}`.

## Contract in `JWire.jl`
- `dispatch_shell_message!` returns concrete `Union{Ok{Bool,WireError},Err{Bool,WireError}}`.
- Any failure inside the handler still emits `["busy", "idle"]` in exact order with matching `parent_header_json`.
