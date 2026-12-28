# Condition: Unknown Comm Target

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 1482-1535.
- `specs/STYLE_BLOOD_JULIA.md` (typed `Err`, no silent failures).

## Specification
When a frontend sends `comm_open` for a `target_name` with no registered handler, the kernel must immediately send `comm_close` for that `comm_id` and return a typed `Err` rather than leaving a zombie comm open.
