# Message: `comm_open`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 1482-1497 (`### Opening a Comm`), from <https://jupyter-client.readthedocs.io/en/latest/messaging.html#opening-a-comm>

## Specification
`comm_open` opens a custom communication channel with `comm_id`, `target_name`, and `data`.

## Contract in `JWire.jl`
- `CommRegistry` maps `target_name::String` to a registered `CommHandler`.
- If `target_name` is registered, `route_comm_open!` records `comm_id => target_name` and calls `on_open`, returning `Ok{Nothing,WireError}(nothing)`.
- If `target_name` is unknown, `route_comm_open!` emits a `comm_close` on IOPub and returns `Err{Nothing,WireError}(WireError(:unknown_comm_target, ...))`.
