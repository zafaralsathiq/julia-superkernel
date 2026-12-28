# Message: `is_complete_request`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 639-656 (`is_complete_request` / `is_complete_reply`).

## Specification
Frontends send `is_complete_request` with `{"code": "<str>"}` when the user presses Enter in a multiline console to decide whether to execute or continue typing.
