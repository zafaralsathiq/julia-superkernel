# Condition: Socket Closed

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 837-862.
- `specs/STYLE_BLOOD_JULIA.md`.

## Specification
When a transport error message indicates a closed/terminated socket (`StateError`, `ETERM`, `closed`, `terminated`), `try_wire` classifies it specifically as `WireError(:socket_closed, msg)` instead of throwing or swallowing it.
