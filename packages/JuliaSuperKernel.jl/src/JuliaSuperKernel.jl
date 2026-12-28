module JuliaSuperKernel

using JInspect
using JWire
using StrictCore

export SuperKernelConfig, SuperKernelSession
export parse_cli_args, check_code_complete, check_code_complete_with_indent, make_callbacks, run_superkernel
export threadpool_status, spawn_interactive, spawn_compute

const VARIABLES_TARGET = "positron.variables"
const INVALID_PARAMS = -32602
const METHOD_NOT_FOUND = -32601

@strict_struct struct SuperKernelConfig
    connection_file::String
    project_path::String
    lsp_port::Int64
    dap_port::Int64
end

mutable struct SuperKernelSession
    inspector::InspectorState
    variables_comm_id::String
    variables_publish::Union{Function,Nothing}
    variables_session::String
    target_module::Module

    SuperKernelSession(target_module::Module = Main) =
        new(InspectorState(), "", nothing, "", target_module)
end

function parse_cli_args(args::Vector{String})::Union{Ok{SuperKernelConfig,String},Err{SuperKernelConfig,String}}
    conn_file = ""
    project_path = ""
    lsp_port = Int64(0)
    dap_port = Int64(0)

    i = 1
    while i <= length(args)
        arg = args[i]
        if arg == "--connection-file" && i < length(args)
            i += 1
            conn_file = args[i]
        elseif arg == "--project" && i < length(args)
            i += 1
            project_path = args[i]
        elseif arg == "--lsp-port" && i < length(args)
            i += 1
            parsed = tryparse(Int64, args[i])
            parsed === nothing && return Err{SuperKernelConfig,String}("Invalid --lsp-port: $(args[i])")
            lsp_port = parsed
        elseif arg == "--dap-port" && i < length(args)
            i += 1
            parsed = tryparse(Int64, args[i])
            parsed === nothing && return Err{SuperKernelConfig,String}("Invalid --dap-port: $(args[i])")
            dap_port = parsed
        elseif arg == "--logfile" && i < length(args)
            i += 1
            # Accepted for compatibility with positron-julia launcher
        elseif isempty(conn_file) && !startswith(arg, "-")
            conn_file = arg
        end
        i += 1
    end

    if isempty(conn_file)
        return Err{SuperKernelConfig,String}("Missing --connection-file <path>")
    end
    return Ok{SuperKernelConfig,String}(SuperKernelConfig(conn_file, project_path, lsp_port, dap_port))
end

const BLOCK_OPENERS = Set{String}([
    "function", "if", "for", "while", "let", "try", "struct",
    "module", "begin", "macro", "quote", "mutable",
])

function _compute_indent(code::AbstractString)::String
    lines = split(code, '\n')
    last_nonempty = ""
    for i in length(lines):-1:1
        s = strip(lines[i])
        if !isempty(s)
            last_nonempty = s
            break
        end
    end
    isempty(last_nonempty) && return ""
    tokens = split(last_nonempty)
    if (!isempty(tokens) && tokens[1] in BLOCK_OPENERS) ||
       endswith(last_nonempty, " do") ||
       last_nonempty == "do" ||
       endswith(last_nonempty, " else") ||
       startswith(last_nonempty, "elseif ") ||
       startswith(last_nonempty, "catch") ||
       startswith(last_nonempty, "finally")
        return "    "
    end
    return ""
end

function check_code_complete(code::AbstractString)::String
    return check_code_complete_with_indent(code).status
end

function check_code_complete_with_indent(code::AbstractString)
    stripped = strip(code)
    isempty(stripped) && return (status = "complete", indent = "")
    ex = try
        Meta.parseall(String(code))
    catch e
        if e isa Meta.ParseError
            return (status = "invalid", indent = "")
        end
        rethrow(e)
    end
    for arg in ex.args
        if Meta.isexpr(arg, :incomplete)
            return (status = "incomplete", indent = _compute_indent(code))
        elseif Meta.isexpr(arg, :error)
            return (status = "invalid", indent = "")
        end
    end
    return (status = "complete", indent = "")
end

function _now_ms(cap::ClockCap = LiveClock())::Int64
    return now_ms(cap)
end

"""
Return the active threadpool sizing: `(default_threads, interactive_threads, has_interactive)`.
"""
function threadpool_status()
    n_def = Threads.threadpoolsize(:default)
    n_int = Threads.threadpoolsize(:interactive)
    return (default_threads = n_def, interactive_threads = n_int, has_interactive = n_int > 0)
end

"""
Spawn low-latency work (heartbeat, `JInspect`, comms) on `:interactive` when available.
Falls back to `:default` if the process was started without an `:interactive` threadpool.
"""
function spawn_interactive(f::Function)::Task
    if Threads.threadpoolsize(:interactive) > 0
        return Threads.@spawn :interactive f()
    end
    return Threads.@spawn :default f()
end

"""
Spawn heavy user compute work on the `:default` threadpool so interactive tasks stay responsive.
"""
function spawn_compute(f::Function)::Task
    return Threads.@spawn :default f()
end

function _emit_variables_event!(session::SuperKernelSession, ctx::Union{CommContext,Nothing} = nothing)
    if ctx === nothing
        (isempty(session.variables_comm_id) || session.variables_publish === nothing) && return
        ctx = CommContext(session.variables_comm_id, VARIABLES_TARGET, "{}", session.variables_session, session.variables_publish)
    end
    ts = _now_ms()
    if session.inspector.version == 0
        snap = refresh!(session.inspector, session.target_module; updated_time = ts)
        send_comm_event!(ctx, "refresh", to_wire_dict(snap))
    else
        upd = update!(session.inspector, session.target_module; updated_time = ts)
        if !isempty(upd.assigned) || !isempty(upd.removed)
            send_comm_event!(ctx, "update", to_wire_dict(upd))
        end
    end
end

function _handle_variables_msg!(session::SuperKernelSession, data_json::AbstractString, ctx::CommContext)
    parsed = parse_jsonrpc_frame(data_json)
    if is_err(parsed)
        send_comm_error!(ctx, nothing, INVALID_PARAMS, "Invalid JSON-RPC payload")
        return
    end
    req = unwrap(parsed)
    method = req.method
    params = req.params
    id = req.id
    ts = _now_ms()

    if method == "list"
        snap = refresh!(session.inspector, session.target_module; updated_time = ts)
        send_comm_msg!(ctx, jsonrpc_result(id, to_wire_dict(snap)))
    elseif method == "inspect"
        raw_path = get(params, "path", String[])
        path = String[string(p) for p in raw_path]
        res = inspect_path(path, session.target_module; updated_time = ts)
        if is_ok(res)
            send_comm_msg!(ctx, jsonrpc_result(id, to_wire_dict(unwrap(res))))
        else
            send_comm_error!(ctx, id, INVALID_PARAMS, unwrap_err(res).message)
        end
    elseif method == "clear" || method == "delete"
        snap = refresh!(session.inspector, session.target_module; updated_time = ts)
        send_comm_msg!(ctx, jsonrpc_result(id, to_wire_dict(snap)))
    else
        send_comm_error!(ctx, id, METHOD_NOT_FOUND, "Unsupported method: $method")
    end
end

function _drain_pipe!(pipe::Pipe, name::String, emit_stream::Function)
    while !eof(pipe)
        chunk = readavailable(pipe)
        if !isempty(chunk)
            emit_stream(name, String(chunk))
        end
    end
end

function _execute_in_module(session::SuperKernelSession, code::AbstractString, silent::Bool, emit_stream::Function)
    out_pipe = Pipe()
    err_pipe = Pipe()

    out_reader = @async _drain_pipe!(out_pipe, "stdout", emit_stream)
    err_reader = @async _drain_pipe!(err_pipe, "stderr", emit_stream)

    value = nothing
    status = "ok"
    err_name = ""
    err_value = ""
    traceback = String[]

    try
        redirect_stdout(out_pipe) do
            redirect_stderr(err_pipe) do
                parsed = Meta.parseall(String(code))
                if Meta.isexpr(parsed, :toplevel)
                    for stmt in parsed.args
                        stmt isa LineNumberNode && continue
                        value = Core.eval(session.target_module, stmt)
                    end
                else
                    value = Core.eval(session.target_module, parsed)
                end
                flush(stdout)
                flush(stderr)
            end
        end
    catch e
        status = "error"
        err_name = string(typeof(e))
        err_value = sprint(showerror, e)
        traceback = [sprint(showerror, e, catch_backtrace())]
    finally
        close(Base.pipe_writer(out_pipe))
        close(Base.pipe_writer(err_pipe))
        wait(out_reader)
        wait(err_reader)
    end

    if !silent
        _emit_variables_event!(session)
    end

    result_text = (status == "ok" && value !== nothing && !endswith(rstrip(code), ";")) ?
        sprint(show, MIME("text/plain"), value) : ""

    return (
        status = status,
        result_text = result_text,
        error_name = err_name,
        error_value = err_value,
        traceback = traceback,
    )
end

function make_callbacks(session::SuperKernelSession = SuperKernelSession())::KernelCallbacks
    return KernelCallbacks(
        (code, silent, emit_stream) -> _execute_in_module(session, code, silent, emit_stream),
        check_code_complete_with_indent,
        (target, comm_id, data_json, ctx) -> begin
            if target == VARIABLES_TARGET
                session.variables_comm_id = comm_id
                session.variables_publish = ctx.publish_fn
                session.variables_session = ctx.session
                _emit_variables_event!(session, ctx)
            end
        end,
        (comm_id, data_json, ctx) -> begin
            if comm_id == session.variables_comm_id || ctx.target_name == VARIABLES_TARGET
                _handle_variables_msg!(session, data_json, ctx)
            end
        end,
        comm_id -> begin
            if comm_id == session.variables_comm_id
                session.variables_comm_id = ""
                session.variables_publish = nothing
            end
        end,
        "Julia $(VERSION) (JuliaSuperKernel 0.1.0)",
        string(VERSION.major, '.', VERSION.minor, '.', VERSION.patch),
    )
end

function run_superkernel(args::Vector{String})::Cint
    cfg_res = parse_cli_args(args)
    if is_err(cfg_res)
        println(stderr, "JuliaSuperKernel: ", unwrap_err(cfg_res))
        return Cint(1)
    end
    cfg = unwrap(cfg_res)

    conn_res = parse_connection_file(cfg.connection_file)
    if is_err(conn_res)
        println(stderr, "JuliaSuperKernel: ", unwrap_err(conn_res).message)
        return Cint(1)
    end

    if !isempty(cfg.project_path) && isdir(cfg.project_path)
        Base.ACTIVE_PROJECT[] = cfg.project_path
    end

    res = run_kernel(unwrap(conn_res), make_callbacks(SuperKernelSession(Main)))
    if is_err(res)
        println(stderr, "JuliaSuperKernel runtime error: ", unwrap_err(res).message)
        return Cint(1)
    end
    return Cint(0)
end

function (@main)(args::Vector{String})::Cint
    return run_superkernel(args)
end

end # module JuliaSuperKernel
