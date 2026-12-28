# Message: `comm_close`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 1515-1535 (`### Tearing Down Comms`), from <https://jupyter-client.readthedocs.io/en/latest/messaging.html#tearing-down-comms>

## Specification
`comm_close` tears down an open comm identified by `comm_id`.

## Contract in `JWire.jl`
- `route_comm_close!` removes `comm_id` from `registry.open_comms` and invokes the target's `on_close` callback if present.
- Closing an unknown `comm_id` is idempotent and returns `Ok{Nothing,WireError}(nothing)`.
