# Message: `shutdown_request`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 837-862 (`shutdown_request` / `shutdown_reply`).

## Specification
The kernel replies with `shutdown_reply` containing `{"status": "ok", "restart": <bool>}` and exits its event loop cleanly.
