# IOPub Message: `stream`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` (IOPub `stream` messages carry `{"name": "stdout" | "stderr", "text": "<chunk>"}`).

## Contract in `JuliaSuperKernel.jl`
- Each non-empty chunk read from `Pipe` is emitted immediately via `emit_stream(name, chunk)` so `for i in 1:5; println(i); sleep(0.4); end` arrives line-by-line in real time.
