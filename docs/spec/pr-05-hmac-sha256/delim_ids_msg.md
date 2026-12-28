# Delimiter: `<IDS|MSG>`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 158-171 (`## The Wire Protocol`), from <https://jupyter-client.readthedocs.io/en/latest/messaging.html#wire-protocol>

## Specification
Every Jupyter ZeroMQ multipart message separates zero or more routing identity frames from the signed payload frames with the literal byte frame `b"<IDS|MSG>"`.

After `<IDS|MSG>`, exactly five frames must follow in order: signature, `header`, `parent_header`, `metadata`, `content`.

## Contract in `JWire.jl`
- `decode_wire_frames` returns `Err{WireMessage,WireError}(WireError(:missing_delimiter, ...))` when `DELIMITER` is absent.
- Returns `Err{WireMessage,WireError}(WireError(:truncated_frame, ...))` when fewer than 5 frames follow `DELIMITER`.
