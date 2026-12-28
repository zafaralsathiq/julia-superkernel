# Condition: Malformed JSON

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 145-196 (`## The Wire Protocol`).
- `specs/STYLE_BLOOD_JULIA.md`.

## Specification
Truncated, non-UTF8, or syntactically invalid JSON in `parse_connection_json`, `parse_jsonrpc_frame`, or `dispatch_shell_message!` must never throw a raw `ArgumentError` or `MethodError`. It maps cleanly to `Err(WireError(:invalid_connection | :invalid_jsonrpc | :dispatch_error, msg))`.
