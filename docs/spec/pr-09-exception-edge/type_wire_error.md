# Type: `WireError`

## Upstream Source
- `docs/raw/pr-02-refinements/julia_types.md` lines 201-217 (`## Composite Types`).
- `specs/STYLE_BLOOD_JULIA.md` (concrete `@strict_struct` error types).

## Specification
```julia
@strict_struct struct WireError
    code::Symbol
    message::String
end
```
Concrete error codes include `:invalid_connection`, `:connection_file_read`, `:invalid_jsonrpc`, `:missing_delimiter`, `:truncated_frame`, `:bad_signature`, `:socket_closed`, `:comm_send_error`, `:dispatch_error`, `:control_dispatch_error`, `:unknown_comm_target`, `:unknown_comm_id`, and `:zmq_runtime_error`.
