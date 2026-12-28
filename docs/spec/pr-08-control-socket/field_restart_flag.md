# Field: `restart` Flag

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 837-858 (`shutdown_request` / `shutdown_reply`).

## Specification
`restart` is a boolean indicating whether shutdown precedes an immediate restart (`true`) or full exit (`false`). `shutdown_reply` must echo the requested `restart` flag verbatim.
