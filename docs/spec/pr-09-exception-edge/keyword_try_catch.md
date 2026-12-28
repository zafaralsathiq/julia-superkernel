# Keywords: `try` / `catch` (Single Outer Adapter)

## Upstream Source
- `docs/raw/blood/guide/effects.md` lines 47-55 (`SilentCatch`/`EmptyCatchSwallow`).
- `specs/STYLE_BLOOD_JULIA.md` ("single outer `try/catch` at FFI/ZMQ edge").

## Contract in `JWire.jl`
`try_wire` is the **only** exception-catching adapter for `ZMQ.jl`, `JSON3.jl`, and file I/O. Every external call wrapped by `try_wire` returns a typed `Err(WireError(code, message))` — never a silent swallow or raw exception.
