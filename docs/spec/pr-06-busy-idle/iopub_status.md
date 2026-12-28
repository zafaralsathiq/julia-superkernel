# IOPub Message: `status`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 1375-1391 (`### Kernel status`), from <https://jupyter-client.readthedocs.io/en/latest/messaging.html#kernel-status>

## Specification
When a kernel begins processing a request, it must immediately publish an IOPub `status` message with `{"execution_state": "busy"}`. When processing and all associated IOPub outputs finish, it must publish `{"execution_state": "idle"}`.

## Contract in `JWire.jl`
- `with_busy_idle(f, publish_fn, session, parent_header_json)` emits `status: busy` before `f()` and `status: idle` in `finally` after `f()` completes.
