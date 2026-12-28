# Condition: Empty Key

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 177-182 (`## The Wire Protocol`), from <https://jupyter-client.readthedocs.io/en/latest/messaging.html#wire-protocol>

## Specification
When the connection file's `key` is the empty string (`""`), authentication and signature verification are disabled and outgoing signature frames are `""`.

## Contract in `JWire.jl`
- `sign_frames("", ...)` returns `""`.
- `verify_signature("", sig, ...)` returns `true` regardless of `sig`.
- `decode_wire_frames` succeeds when `key == ""` and the frame layout after `<IDS|MSG>` is valid.
