# Algorithm: HMAC-SHA256 Concatenation Order

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 177-196 (`## The Wire Protocol`), from <https://jupyter-client.readthedocs.io/en/latest/messaging.html#wire-protocol>

## Specification
The signature frame is the lowercase hex digest of HMAC-SHA256 keyed by the connection file's shared `key`, updated in exact order over:
1. `header`
2. `parent_header`
3. `metadata`
4. `content`

## Contract in `JWire.jl`
- `sign_frames` feeds `header_json`, `parent_header_json`, `metadata_json`, and `content_json` into `SHA.HMAC_CTX(SHA.SHA256_CTX(), key_bytes)` in that exact order and returns `bytes2hex`.
- Verified against an independently computed Python `hmac.new(..., hashlib.sha256).hexdigest()` vector.
- `decode_wire_frames` returns concrete `Union{Ok{WireMessage,WireError},Err{WireMessage,WireError}}` and rejects tampered payload frames or mismatched signatures with `:bad_signature`.
- Signature comparison uses a constant-time byte loop rather than short-circuit `==`.
