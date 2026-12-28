module JWire

using Dates
using JSON3
using SHA
using StrictCore
using UUIDs
using ZMQ

export WireError, ConnectionInfo, WireMessage, CommContext, CommHandler, CommRegistry, KernelCallbacks
export register_comm_target!, route_comm_open!, route_comm_msg!, route_comm_close!, comm_info_dict
export try_wire, parse_connection_json, parse_connection_file
export sign_frames, verify_signature, encode_wire_frames, decode_wire_frames
export make_header, jsonrpc_result, jsonrpc_error, jsonrpc_notification, parse_jsonrpc_frame
export send_comm_open!, send_comm_msg!, send_comm_event!, send_comm_error!, with_busy_idle, dispatch_shell_message!, dispatch_control_message!
export run_kernel

const DELIMITER = Vector{UInt8}(codeunits("<IDS|MSG>"))
const PROTOCOL_VERSION = "5.4"
const _UNIX_EPOCH = Dates.DateTime(1970, 1, 1)
const JsonRpcFrame = NamedTuple{(:id, :method, :params),Tuple{Any,String,Dict{String,Any}}}

@strict_struct struct WireError
    code::Symbol
    message::String
end

@strict_struct struct ConnectionInfo
    ip::String
    transport::String
    signature_scheme::String
    key::String
    shell_port::Int64
    iopub_port::Int64
    stdin_port::Int64
    control_port::Int64
    hb_port::Int64
end

@strict_struct struct WireMessage
    identities::Vector{Vector{UInt8}}
    header_json::String
    parent_header_json::String
    metadata_json::String
    content_json::String
end

function _classify_wire_error(e, default_code::Symbol)::WireError
    msg = sprint(showerror, e)
    lower = lowercase(msg)
    if occursin("socket operation on non-socket", lower) ||
       occursin("eterm", lower) ||
       occursin("context was terminated", lower) ||
       occursin("socket closed", lower) ||
       occursin("stateerror", lowercase(string(typeof(e))))
        return WireError(:socket_closed, msg)
    end
    return WireError(default_code, msg)
end

"""
Single outer exception adapter for external throwing libraries (`ZMQ`, `JSON3`, file I/O).
Converts thrown exceptions into typed `Err(WireError)` values, classifying closed/terminated
sockets specifically as `:socket_closed`.
"""
function try_wire(f, ::Type{T}, code::Symbol = :io_error)::Union{Ok{T,WireError},Err{T,WireError}} where {T}
    try
        return Ok{T,WireError}(f())
    catch e
        return Err{T,WireError}(_classify_wire_error(e, code))
    end
end

function try_wire(f, code::Symbol = :io_error)::Union{Ok{Any,WireError},Err{Any,WireError}}
    try
        return Ok{Any,WireError}(f())
    catch e
        return Err{Any,WireError}(_classify_wire_error(e, code))
    end
end

function endpoint(conn::ConnectionInfo, port::Int64)::String
    return "$(conn.transport)://$(conn.ip):$(port)"
end

function parse_connection_json(
    raw::AbstractString,
)::Union{Ok{ConnectionInfo,WireError},Err{ConnectionInfo,WireError}}
    return try_wire(ConnectionInfo, :invalid_connection) do
        obj = JSON3.read(raw)
        ConnectionInfo(
            String(obj.ip),
            String(obj.transport),
            String(get(obj, :signature_scheme, "hmac-sha256")),
            String(get(obj, :key, "")),
            Int64(obj.shell_port),
            Int64(obj.iopub_port),
            Int64(obj.stdin_port),
            Int64(obj.control_port),
            Int64(obj.hb_port),
        )
    end
end

function parse_connection_file(
    path::AbstractString,
)::Union{Ok{ConnectionInfo,WireError},Err{ConnectionInfo,WireError}}
    read_res = try_wire(String, :connection_file_read) do
        read(path, String)
    end
    if is_err(read_res)
        return Err{ConnectionInfo,WireError}(unwrap_err(read_res))
    end
    return parse_connection_json(unwrap(read_res))
end

function sign_frames(
    key::AbstractString,
    header_json::AbstractString,
    parent_header_json::AbstractString,
    metadata_json::AbstractString,
    content_json::AbstractString,
)::String
    isempty(key) && return ""
    key_bytes = Vector{UInt8}(codeunits(key))
    ctx = SHA.HMAC_CTX(SHA.SHA256_CTX(), key_bytes)
    SHA.update!(ctx, Vector{UInt8}(codeunits(header_json)))
    SHA.update!(ctx, Vector{UInt8}(codeunits(parent_header_json)))
    SHA.update!(ctx, Vector{UInt8}(codeunits(metadata_json)))
    SHA.update!(ctx, Vector{UInt8}(codeunits(content_json)))
    return bytes2hex(SHA.digest!(ctx))
end

function _constant_time_eq(a::AbstractString, b::AbstractString)::Bool
    ba = codeunits(a)
    bb = codeunits(b)
    length(ba) == length(bb) || return false
    diff = UInt8(0)
    @inbounds for i in eachindex(ba)
        diff |= xor(ba[i], bb[i])
    end
    return diff == UInt8(0)
end

function verify_signature(
    key::AbstractString,
    sig::AbstractString,
    header_json::AbstractString,
    parent_header_json::AbstractString,
    metadata_json::AbstractString,
    content_json::AbstractString,
)::Bool
    isempty(key) && return true
    expected = sign_frames(key, header_json, parent_header_json, metadata_json, content_json)
    return _constant_time_eq(sig, expected)
end

function encode_wire_frames(msg::WireMessage, key::AbstractString)::Vector{Vector{UInt8}}
    sig = sign_frames(key, msg.header_json, msg.parent_header_json, msg.metadata_json, msg.content_json)
    frames = Vector{Vector{UInt8}}()
    append!(frames, msg.identities)
    push!(frames, DELIMITER)
    push!(frames, Vector{UInt8}(codeunits(sig)))
    push!(frames, Vector{UInt8}(codeunits(msg.header_json)))
    push!(frames, Vector{UInt8}(codeunits(msg.parent_header_json)))
    push!(frames, Vector{UInt8}(codeunits(msg.metadata_json)))
    push!(frames, Vector{UInt8}(codeunits(msg.content_json)))
    return frames
end

function decode_wire_frames(
    frames::Vector{Vector{UInt8}},
    key::AbstractString,
)::Union{Ok{WireMessage,WireError},Err{WireMessage,WireError}}
    delim_idx = findfirst(==(DELIMITER), frames)
    if delim_idx === nothing
        return Err{WireMessage,WireError}(WireError(:missing_delimiter, "Jupyter message missing <IDS|MSG> delimiter"))
    end
    if length(frames) < delim_idx + 5
        return Err{WireMessage,WireError}(WireError(:truncated_frame, "Jupyter message has fewer than 5 frames after delimiter"))
    end
    identities = frames[1:(delim_idx - 1)]
    sig = String(copy(frames[delim_idx + 1]))
    header_json = String(copy(frames[delim_idx + 2]))
    parent_json = String(copy(frames[delim_idx + 3]))
    metadata_json = String(copy(frames[delim_idx + 4]))
    content_json = String(copy(frames[delim_idx + 5]))

    if !verify_signature(key, sig, header_json, parent_json, metadata_json, content_json)
        return Err{WireMessage,WireError}(WireError(:bad_signature, "HMAC-SHA256 signature mismatch"))
    end

    return Ok{WireMessage,WireError}(WireMessage(identities, header_json, parent_json, metadata_json, content_json))
end

function make_header(
    msg_type::AbstractString,
    session::AbstractString;
    username::AbstractString = "julia",
    msg_id::AbstractString = string(uuid4()),
    clock::ClockCap = LiveClock(),
)::String
    now_iso = Dates.format(_UNIX_EPOCH + Dates.Millisecond(now_ms(clock)), dateformat"yyyy-mm-ddTHH:MM:SS.sssZ")
    return JSON3.write(Dict(
        "msg_id" => String(msg_id),
        "username" => String(username),
        "session" => String(session),
        "date" => now_iso,
        "msg_type" => String(msg_type),
        "version" => PROTOCOL_VERSION,
    ))
end

function jsonrpc_result(id, result)::String
    return JSON3.write(Dict("jsonrpc" => "2.0", "id" => id, "result" => result))
end

function jsonrpc_error(id, code::Int, message::AbstractString)::String
    return JSON3.write(Dict(
        "jsonrpc" => "2.0",
        "id" => id,
        "error" => Dict("code" => code, "message" => String(message)),
    ))
end

function jsonrpc_notification(method::AbstractString, params)::String
    return JSON3.write(Dict(
        "jsonrpc" => "2.0",
        "method" => String(method),
        "params" => params,
    ))
end

"""
Parse a JSON-RPC request frame into `(id, method, params::Dict{String,Any})`.
"""
function parse_jsonrpc_frame(
    raw::AbstractString,
)::Union{Ok{JsonRpcFrame,WireError},Err{JsonRpcFrame,WireError}}
    return try_wire(JsonRpcFrame, :invalid_jsonrpc) do
        obj = JSON3.read(raw, Dict{String,Any})
        method = string(get(obj, "method", ""))
        id = get(obj, "id", nothing)
        raw_params = get(obj, "params", Dict{String,Any}())
        params = raw_params isa Dict{String,Any} ? raw_params : Dict{String,Any}()
        JsonRpcFrame((id, method, params))
    end
end

"""
Context passed to comm handlers so replies carry the exact `parent_header_json`
of the originating `comm_open` or `comm_msg` frame (required for Positron RPC correlation).
"""
struct CommContext
    comm_id::String
    target_name::String
    parent_header_json::String
    session::String
    publish_fn::Function
end

function send_comm_open!(
    publish_fn::Function,
    session::AbstractString,
    parent_header_json::AbstractString,
    target_name::AbstractString,
    comm_id::AbstractString,
    data_json::AbstractString = "{}",
)::Union{Ok{Nothing,WireError},Err{Nothing,WireError}}
    return try_wire(Nothing, :comm_open_error) do
        header = make_header("comm_open", session)
        parsed = JSON3.read(data_json)
        content = JSON3.write(Dict(
            "comm_id" => String(comm_id),
            "target_name" => String(target_name),
            "data" => parsed,
        ))
        topic = Vector{UInt8}(codeunits("comm_open"))
        out = WireMessage([topic], header, String(parent_header_json), "{}", content)
        publish_fn(out)
        nothing
    end
end

function send_comm_msg!(
    ctx::CommContext,
    data_json::AbstractString,
)::Union{Ok{Nothing,WireError},Err{Nothing,WireError}}
    return try_wire(Nothing, :comm_send_error) do
        header = make_header("comm_msg", ctx.session)
        parsed = JSON3.read(data_json)
        content = JSON3.write(Dict("comm_id" => ctx.comm_id, "data" => parsed))
        topic = Vector{UInt8}(codeunits("comm_msg"))
        out = WireMessage([topic], header, ctx.parent_header_json, "{}", content)
        ctx.publish_fn(out)
        nothing
    end
end

function send_comm_event!(
    ctx::CommContext,
    method::AbstractString,
    params,
)::Union{Ok{Nothing,WireError},Err{Nothing,WireError}}
    return send_comm_msg!(ctx, jsonrpc_notification(method, params))
end

function send_comm_error!(
    ctx::CommContext,
    id,
    code::Int,
    message::AbstractString,
)::Union{Ok{Nothing,WireError},Err{Nothing,WireError}}
    return send_comm_msg!(ctx, jsonrpc_error(id, code, message))
end

struct CommHandler
    on_open::Function
    on_msg::Function
    on_close::Function
end

mutable struct CommRegistry
    handlers::Dict{String,CommHandler}
    open_comms::Dict{String,String}

    CommRegistry() = new(Dict{String,CommHandler}(), Dict{String,String}())
end

function register_comm_target!(registry::CommRegistry, target_name::AbstractString, handler::CommHandler)
    registry.handlers[String(target_name)] = handler
    return registry
end

function _emit_comm_close(publish_fn::Function, session::String, parent_header_json::String, comm_id::String)
    header = make_header("comm_close", session)
    content = JSON3.write(Dict("comm_id" => comm_id, "data" => Dict()))
    publish_fn(WireMessage([Vector{UInt8}(codeunits("comm_close"))], header, parent_header_json, "{}", content))
end

function route_comm_open!(
    registry::CommRegistry,
    target_name::AbstractString,
    comm_id::AbstractString,
    data_json::AbstractString,
    ctx::CommContext,
)::Union{Ok{Nothing,WireError},Err{Nothing,WireError}}
    target = String(target_name)
    cid = String(comm_id)
    handler = get(registry.handlers, target, nothing)
    if handler === nothing
        _emit_comm_close(ctx.publish_fn, ctx.session, ctx.parent_header_json, cid)
        return Err{Nothing,WireError}(WireError(:unknown_comm_target, "No handler registered for comm target '$target'"))
    end
    registry.open_comms[cid] = target
    handler.on_open(cid, String(data_json), ctx)
    return Ok{Nothing,WireError}(nothing)
end

function route_comm_msg!(
    registry::CommRegistry,
    comm_id::AbstractString,
    data_json::AbstractString,
    ctx::CommContext,
)::Union{Ok{Nothing,WireError},Err{Nothing,WireError}}
    cid = String(comm_id)
    target = get(registry.open_comms, cid, nothing)
    if target === nothing
        return Err{Nothing,WireError}(WireError(:unknown_comm_id, "Comm '$cid' is not open"))
    end
    handler = get(registry.handlers, target, nothing)
    if handler === nothing
        return Err{Nothing,WireError}(WireError(:unknown_comm_target, "Handler missing for comm target '$target'"))
    end
    handler.on_msg(cid, String(data_json), ctx)
    return Ok{Nothing,WireError}(nothing)
end

function route_comm_close!(
    registry::CommRegistry,
    comm_id::AbstractString,
)::Union{Ok{Nothing,WireError},Err{Nothing,WireError}}
    cid = String(comm_id)
    target = pop!(registry.open_comms, cid, nothing)
    target === nothing && return Ok{Nothing,WireError}(nothing)
    handler = get(registry.handlers, target, nothing)
    handler !== nothing && handler.on_close(cid)
    return Ok{Nothing,WireError}(nothing)
end

function comm_info_dict(
    registry::CommRegistry,
    target_filter::AbstractString = "",
)::Dict{String,Dict{String,String}}
    out = Dict{String,Dict{String,String}}()
    for (cid, target) in registry.open_comms
        if isempty(target_filter) || target == target_filter
            out[cid] = Dict("target_name" => target)
        end
    end
    return out
end

struct KernelCallbacks
    on_execute::Function
    on_is_complete::Function
    on_comm_open::Function
    on_comm_msg::Function
    on_comm_close::Function
    banner::String
    language_version::String
end

function _emit_status(publish_fn::Function, session::String, parent_header_json::String, state::String)
    header = make_header("status", session)
    content = JSON3.write(Dict("execution_state" => state))
    publish_fn(WireMessage([Vector{UInt8}(codeunits("status"))], header, parent_header_json, "{}", content))
end

function _emit_stream(publish_fn::Function, session::String, parent_header_json::String, name::String, text::String)
    isempty(text) && return
    header = make_header("stream", session)
    content = JSON3.write(Dict("name" => name, "text" => text))
    publish_fn(WireMessage([Vector{UInt8}(codeunits("stream"))], header, parent_header_json, "{}", content))
end

"""
Guarantees `status: busy` is emitted before `f()` and `status: idle` is emitted
after `f()` completes, even when `f()` returns an `Err` or throws.
"""
function with_busy_idle(
    f::Function,
    publish_fn::Function,
    session::String,
    parent_header_json::String,
)
    _emit_status(publish_fn, session, parent_header_json, "busy")
    try
        return f()
    finally
        _emit_status(publish_fn, session, parent_header_json, "idle")
    end
end

"""
Pure message dispatcher used by both the live ZeroMQ loop and offline unit tests.
Returns `Union{Ok{Bool,WireError},Err{Bool,WireError}}` where `true` signals shutdown.
"""
function dispatch_shell_message!(
    msg::WireMessage,
    session::String,
    execution_count_ref::Base.RefValue{Int},
    comm_targets::Dict{String,String},
    callbacks::KernelCallbacks,
    reply_fn::Function,
    publish_fn::Function,
)::Union{Ok{Bool,WireError},Err{Bool,WireError}}
    return try_wire(Bool, :dispatch_error) do
        header = JSON3.read(msg.header_json)
        content = JSON3.read(msg.content_json)
        msg_type = String(header.msg_type)

        with_busy_idle(publish_fn, session, msg.header_json) do
            should_shutdown = false

            if msg_type == "kernel_info_request"
                reply_content = JSON3.write(Dict(
                    "status" => "ok",
                    "protocol_version" => PROTOCOL_VERSION,
                    "implementation" => "julia-superkernel",
                    "implementation_version" => "0.1.0",
                    "language_info" => Dict(
                        "name" => "julia",
                        "version" => callbacks.language_version,
                        "mimetype" => "application/julia",
                        "file_extension" => ".jl",
                    ),
                    "banner" => callbacks.banner,
                    "help_links" => [
                        Dict("text" => "Julia Documentation", "url" => "https://docs.julialang.org/"),
                    ],
                ))
                reply_fn(WireMessage(msg.identities, make_header("kernel_info_reply", session), msg.header_json, "{}", reply_content))

            elseif msg_type == "is_complete_request"
                code = String(get(content, :code, ""))
                res_ic = callbacks.on_is_complete(code)
                if res_ic isa NamedTuple
                    status = String(res_ic.status)
                    indent = String(get(res_ic, :indent, ""))
                else
                    status = String(res_ic)
                    indent = ""
                end
                payload = status == "incomplete" ?
                    Dict("status" => status, "indent" => indent) :
                    Dict("status" => status)
                reply_content = JSON3.write(payload)
                reply_fn(WireMessage(msg.identities, make_header("is_complete_reply", session), msg.header_json, "{}", reply_content))

            elseif msg_type == "comm_open"
                comm_id = String(get(content, :comm_id, ""))
                target = String(get(content, :target_name, ""))
                data_json = JSON3.write(get(content, :data, Dict()))
                if !isempty(comm_id)
                    comm_targets[comm_id] = target
                    ctx = CommContext(comm_id, target, msg.header_json, session, publish_fn)
                    callbacks.on_comm_open(target, comm_id, data_json, ctx)
                end

            elseif msg_type == "comm_msg"
                comm_id = String(get(content, :comm_id, ""))
                target = get(comm_targets, comm_id, "")
                data_json = JSON3.write(get(content, :data, Dict()))
                ctx = CommContext(comm_id, target, msg.header_json, session, publish_fn)
                callbacks.on_comm_msg(comm_id, data_json, ctx)

            elseif msg_type == "comm_close"
                comm_id = String(get(content, :comm_id, ""))
                delete!(comm_targets, comm_id)
                callbacks.on_comm_close(comm_id)

            elseif msg_type == "comm_info_request"
                target_filter = String(get(content, :target_name, ""))
                comms = Dict{String,Dict{String,String}}()
                for (cid, target) in comm_targets
                    if isempty(target_filter) || target == target_filter
                        comms[cid] = Dict("target_name" => target)
                    end
                end
                reply_content = JSON3.write(Dict("status" => "ok", "comms" => comms))
                reply_fn(WireMessage(msg.identities, make_header("comm_info_reply", session), msg.header_json, "{}", reply_content))

            elseif msg_type == "execute_request"
                code = String(get(content, :code, ""))
                silent = Bool(get(content, :silent, false))
                store_history = Bool(get(content, :store_history, !silent))
                if store_history
                    execution_count_ref[] += 1
                end
                ecount = execution_count_ref[]

                if !silent
                    exec_input = JSON3.write(Dict("code" => code, "execution_count" => ecount))
                    publish_fn(WireMessage([Vector{UInt8}(codeunits("execute_input"))], make_header("execute_input", session), msg.header_json, "{}", exec_input))
                end

                exec_res = callbacks.on_execute(code, silent, (name, text) -> _emit_stream(publish_fn, session, msg.header_json, name, text))
                status = String(exec_res.status)

                if status == "ok"
                    if !silent && !isempty(exec_res.result_text)
                        res_content = JSON3.write(Dict(
                            "execution_count" => ecount,
                            "data" => Dict("text/plain" => exec_res.result_text),
                            "metadata" => Dict(),
                        ))
                        publish_fn(WireMessage([Vector{UInt8}(codeunits("execute_result"))], make_header("execute_result", session), msg.header_json, "{}", res_content))
                    end
                    reply_content = JSON3.write(Dict(
                        "status" => "ok",
                        "execution_count" => ecount,
                        "payload" => Any[],
                        "user_expressions" => Dict(),
                    ))
                else
                    err_content = JSON3.write(Dict(
                        "ename" => exec_res.error_name,
                        "evalue" => exec_res.error_value,
                        "traceback" => exec_res.traceback,
                    ))
                    publish_fn(WireMessage([Vector{UInt8}(codeunits("error"))], make_header("error", session), msg.header_json, "{}", err_content))
                    reply_content = JSON3.write(Dict(
                        "status" => "error",
                        "execution_count" => ecount,
                        "ename" => exec_res.error_name,
                        "evalue" => exec_res.error_value,
                        "traceback" => exec_res.traceback,
                    ))
                end
                reply_fn(WireMessage(msg.identities, make_header("execute_reply", session), msg.header_json, "{}", reply_content))

            elseif msg_type == "shutdown_request"
                restart = Bool(get(content, :restart, false))
                reply_content = JSON3.write(Dict("status" => "ok", "restart" => restart))
                reply_fn(WireMessage(msg.identities, make_header("shutdown_reply", session), msg.header_json, "{}", reply_content))
                should_shutdown = true
            end

            should_shutdown
        end
    end
end

"""
Handles `shutdown_request` and `interrupt_request` on the Jupyter `control` channel.
Returns `Union{Ok{Bool,WireError},Err{Bool,WireError}}` where `true` signals shutdown.
"""
function dispatch_control_message!(
    msg::WireMessage,
    session::String,
    reply_fn::Function,
    publish_fn::Function;
    on_interrupt::Function = () -> nothing,
)::Union{Ok{Bool,WireError},Err{Bool,WireError}}
    return try_wire(Bool, :control_dispatch_error) do
        header = JSON3.read(msg.header_json)
        content = JSON3.read(msg.content_json)
        msg_type = String(header.msg_type)

        with_busy_idle(publish_fn, session, msg.header_json) do
            if msg_type == "shutdown_request"
                restart = Bool(get(content, :restart, false))
                reply_content = JSON3.write(Dict("status" => "ok", "restart" => restart))
                reply_fn(WireMessage(msg.identities, make_header("shutdown_reply", session), msg.header_json, "{}", reply_content))
                return true
            elseif msg_type == "interrupt_request"
                on_interrupt()
                reply_content = JSON3.write(Dict("status" => "ok"))
                reply_fn(WireMessage(msg.identities, make_header("interrupt_reply", session), msg.header_json, "{}", reply_content))
                return false
            end
            return false
        end
    end
end

function _send_multipart(sock::ZMQ.Socket, frames::Vector{Vector{UInt8}})
    n = length(frames)
    for i in 1:n
        ZMQ.send(sock, frames[i]; more = i < n)
    end
end

function _recv_multipart(sock::ZMQ.Socket)::Vector{Vector{UInt8}}
    frames = Vector{Vector{UInt8}}()
    while true
        push!(frames, ZMQ.recv(sock, Vector{UInt8}))
        sock.rcvmore || break
    end
    return frames
end

function _default_spawn_interactive(f::Function)::Task
    if Threads.threadpoolsize(:interactive) > 0
        return Threads.@spawn :interactive f()
    end
    return Threads.@spawn :default f()
end

"""
Run the blocking ZeroMQ kernel loop until a `shutdown_request` arrives.
"""
function run_kernel(
    conn::ConnectionInfo,
    callbacks::KernelCallbacks;
    spawn_interactive::Function = _default_spawn_interactive,
)::Union{Ok{Nothing,WireError},Err{Nothing,WireError}}
    return try_wire(Nothing, :zmq_runtime_error) do
        ctx = ZMQ.Context()
        shell = ZMQ.Socket(ctx, ZMQ.ROUTER)
        iopub = ZMQ.Socket(ctx, ZMQ.PUB)
        control = ZMQ.Socket(ctx, ZMQ.ROUTER)
        stdin_sock = ZMQ.Socket(ctx, ZMQ.ROUTER)
        hb = ZMQ.Socket(ctx, ZMQ.REP)

        ZMQ.bind(shell, endpoint(conn, conn.shell_port))
        ZMQ.bind(iopub, endpoint(conn, conn.iopub_port))
        ZMQ.bind(control, endpoint(conn, conn.control_port))
        ZMQ.bind(stdin_sock, endpoint(conn, conn.stdin_port))
        ZMQ.bind(hb, endpoint(conn, conn.hb_port))

        session = string(uuid4())
        execution_count_ref = Ref(0)
        comm_targets = Dict{String,String}()
        shutdown = Ref(false)

        publish_lock = ReentrantLock()
        publish_fn = (out::WireMessage) -> lock(publish_lock) do
            _send_multipart(iopub, encode_wire_frames(out, conn.key))
        end

        hb_task = spawn_interactive() do
            while !shutdown[]
                try
                    bytes = ZMQ.recv(hb, Vector{UInt8})
                    ZMQ.send(hb, bytes)
                catch e
                    shutdown[] || @warn "JWire heartbeat stopped" error = sprint(showerror, e)
                    break
                end
            end
        end

        control_task = spawn_interactive() do
            while !shutdown[]
                try
                    frames = _recv_multipart(control)
                    decoded = decode_wire_frames(frames, conn.key)
                    if is_err(decoded)
                        @warn "JWire rejected malformed control frame" error = unwrap_err(decoded)
                        continue
                    end
                    ctl_reply = (out::WireMessage) -> _send_multipart(control, encode_wire_frames(out, conn.key))
                    res = dispatch_control_message!(unwrap(decoded), session, ctl_reply, publish_fn)
                    if is_ok(res) && unwrap(res) === true
                        shutdown[] = true
                        close(shell)
                        break
                    elseif is_err(res)
                        @warn "JWire control dispatch error" error = unwrap_err(res)
                    end
                catch e
                    shutdown[] || @warn "JWire control loop stopped" error = sprint(showerror, e)
                    break
                end
            end
        end

        try
            try
                while !shutdown[]
                    frames = _recv_multipart(shell)
                    decoded = decode_wire_frames(frames, conn.key)
                    if is_err(decoded)
                        @warn "JWire rejected malformed frame" error = unwrap_err(decoded)
                        continue
                    end
                    reply_fn = (out::WireMessage) -> _send_multipart(shell, encode_wire_frames(out, conn.key))
                    res = dispatch_shell_message!(
                        unwrap(decoded),
                        session,
                        execution_count_ref,
                        comm_targets,
                        callbacks,
                        reply_fn,
                        publish_fn,
                    )
                    if is_ok(res) && unwrap(res) === true
                        shutdown[] = true
                    elseif is_err(res)
                        @warn "JWire dispatch error" error = unwrap_err(res)
                    end
                end
            catch e
                shutdown[] || rethrow(e)
            end
        finally
            shutdown[] = true
            isopen(hb) && close(hb)
            isopen(stdin_sock) && close(stdin_sock)
            isopen(control) && close(control)
            isopen(iopub) && close(iopub)
            isopen(shell) && close(shell)
            close(ctx)
            wait(hb_task)
            wait(control_task)
        end
        nothing
    end
end

end # module JWire
