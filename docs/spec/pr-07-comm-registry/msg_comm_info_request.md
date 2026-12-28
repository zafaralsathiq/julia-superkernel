# Message: `comm_info_request`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 693-715 (`comm_info_request` / `comm_info_reply`).

## Specification
`comm_info_request` optionally specifies `target_name`; `comm_info_reply` responds with `{"status": "ok", "comms": {<comm_id>: {"target_name": <target>}}}` for all matching currently open comms.

## Contract in `JWire.jl`
- `comm_info_dict(registry, target_filter)` returns the filtered `Dict{String,Dict{String,String}}`.
- `dispatch_shell_message!` handles `comm_info_request` and replies with `comm_info_reply`.
