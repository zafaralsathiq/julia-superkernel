# Message: `interrupt_request`

## Upstream Source
- `docs/raw/pr-05-hmac-sha256/jupyter_messaging.md` lines 866-880 (`interrupt_request` / `interrupt_reply`).

## Specification
`interrupt_request` asks the kernel to interrupt active execution and reply with `interrupt_reply` (`{"status": "ok"}`).

## Contract in `JWire.jl`
- `dispatch_control_message!` accepts an optional `on_interrupt::Function` callback, invokes it, emits `busy` → `idle`, replies with `interrupt_reply`, and returns `Ok{Bool,WireError}(false)` (keep running).
