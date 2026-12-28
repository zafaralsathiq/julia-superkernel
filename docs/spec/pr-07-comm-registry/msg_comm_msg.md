# Message: `comm_msg`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 1498-1514 (`### Comm Messages`), from <https://jupyter-client.readthedocs.io/en/latest/messaging.html#comm-messages>

## Specification
`comm_msg` carries arbitrary JSON `data` for an open `comm_id`.

## Contract in `JWire.jl`
- `route_comm_msg!` looks up `comm_id` in `registry.open_comms`, dispatches to the registered target's `on_msg`, and returns `Ok{Nothing,WireError}(nothing)`.
- Unknown `comm_id` returns `Err{Nothing,WireError}(WireError(:unknown_comm_id, ...))` without throwing.
