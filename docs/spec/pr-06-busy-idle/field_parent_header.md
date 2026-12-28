# Field: `parent_header` on `status`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` line 93 (`### Parent header`) and line 1390 (`### Kernel status`).

## Specification
`parent_header` copies the originating request's `header` so clients correlate `busy`, intermediate IOPub outputs, and `idle` to the exact request that caused them.

## Contract in `JWire.jl`
- Both `busy` and `idle` status messages emitted by `with_busy_idle` carry the exact `msg.header_json` as `parent_header_json`.
