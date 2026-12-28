# Channel: `control` (ROUTER / DEALER)

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 860 and 1546 (Jupyter Protocol 5.4 control channel note).

## Specification
In Jupyter protocol 5.4, control messages (`shutdown_request`, `interrupt_request`) arrive on the dedicated `control` ROUTER socket so they are processed independently of queued `shell` work.

## Contract in `JWire.jl`
- `run_kernel` binds `control` and handles control messages via `dispatch_control_message!`.
- Clean shutdown closes `control`, `hb`, `stdin_sock`, `iopub`, `shell`, and `ctx` with no orphan sockets.
