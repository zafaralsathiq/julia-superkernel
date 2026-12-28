module JuliaSuperKernel

using JDap
using JInspect
using JLiveLSP
using JPlotSink
using JTableView
using JWire
using StrictCore

export SuperKernelConfig, SuperKernelSession
export parse_cli_args, check_code_complete, check_code_complete_with_indent, make_callbacks, run_superkernel
export threadpool_status, spawn_interactive, spawn_compute
export live_completions, live_diagnostics

const VARIABLES_TARGET = "positron.variables"
const DATA_EXPLORER_TARGET = "positron.dataExplorer"
const PLOT_TARGET = "positron.plot"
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
    data_explorers::Dict{String,TableViewState}
    data_explorer_next_id::Int64
    plot_sink::PlotSink
    plot_comms::Dict{String,PlotPayload}
    plot_comm_id::String
    plot_publish::Union{Function,Nothing}
    plot_session::String
    last_publish::Union{Function,Nothing}
    last_session::String
    comms::CommRegistry
    dap::DapSession
    target_module::Module

    SuperKernelSession(target_module::Module = Main) =
        new(
            InspectorState(),
            "", nothing, "",
            Dict{String,TableViewState}(),
            Int64(0),
            PlotSink(),
            Dict{String,PlotPayload}(),
            "", nothing, "",
            nothing, "",
            CommRegistry(),
            DapSession(),
            target_module,
        )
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

"""
Return live `Main` symbol and `Tables.jl` column completions for `prefix`.
"""
function live_completions(
    session::SuperKernelSession,
    prefix::AbstractString = "",
)::Vector{CompletionItem}
    return complete_symbols(session.target_module, prefix)
end

"""
Run keystroke `Base.JuliaSyntax` + `jcheck` AST diagnostics on `code`.
"""
function live_diagnostics(
    code::AbstractString;
    strict_all::Bool = false,
)::Vector{LiveDiagnostic}
    return check_keystroke(code; strict_all = strict_all)
end

function _emit_variables_event!(session::SuperKernelSession, ctx::Union{CommContext,Nothing} = nothing)
    if ctx === nothing
        (isempty(session.variables_comm_id) || session.variables_publish === nothing) && return
        ctx = CommContext(session.variables_comm_id, VARIABLES_TARGET, "{}", session.variables_session, session.variables_publish)
    end
    ts = _now_ms()
    if session.inspector.version == 0
        snap = refresh!(session.inspector, session.target_module; updated_time = ts)
        send_comm_event!(ctx, "refresh", JInspect.to_wire_dict(snap))
    else
        upd = update!(session.inspector, session.target_module; updated_time = ts)
        if !isempty(upd.assigned) || !isempty(upd.removed)
            send_comm_event!(ctx, "update", JInspect.to_wire_dict(upd))
        end
    end
end

function _open_data_explorer_for_value!(
    session::SuperKernelSession,
    value,
    title::AbstractString,
    ctx::CommContext,
)::Union{Ok{String,TableError},Err{String,TableError}}
    tv_res = open_table_view(value, title)
    if is_err(tv_res)
        return Err{String,TableError}(unwrap_err(tv_res)::TableError)
    end
    session.data_explorer_next_id += 1
    de_id = "de-$(session.data_explorer_next_id)"
    while haskey(session.data_explorers, de_id)
        session.data_explorer_next_id += 1
        de_id = "de-$(session.data_explorer_next_id)"
    end
    session.data_explorers[de_id] = unwrap(tv_res)::TableViewState
    session.comms.open_comms[de_id] = DATA_EXPLORER_TARGET
    send_comm_open!(ctx.publish_fn, ctx.session, ctx.parent_header_json, DATA_EXPLORER_TARGET, de_id, "{}")
    return Ok{String,TableError}(de_id)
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
        send_comm_msg!(ctx, jsonrpc_result(id, JInspect.to_wire_dict(snap)))
    elseif method == "inspect"
        raw_path = get(params, "path", String[])
        path = String[string(p) for p in raw_path]
        res = inspect_path(path, session.target_module; updated_time = ts)
        if is_ok(res)
            send_comm_msg!(ctx, jsonrpc_result(id, JInspect.to_wire_dict(unwrap(res))))
        else
            send_comm_error!(ctx, id, INVALID_PARAMS, unwrap_err(res).message)
        end
    elseif method == "view"
        raw_path = get(params, "path", String[])
        path = String[string(p) for p in raw_path]
        if isempty(path)
            send_comm_error!(ctx, id, INVALID_PARAMS, "Empty path")
            return
        end
        val_res = resolve_path(path, session.target_module)
        if is_err(val_res)
            send_comm_error!(ctx, id, INVALID_PARAMS, unwrap_err(val_res).message)
            return
        end
        open_res = _open_data_explorer_for_value!(session, unwrap(val_res), path[end], ctx)
        if is_ok(open_res)
            send_comm_msg!(ctx, jsonrpc_result(id, unwrap(open_res)))
        else
            send_comm_error!(ctx, id, INVALID_PARAMS, unwrap_err(open_res).message)
        end
    elseif method == "clear" || method == "delete"
        snap = refresh!(session.inspector, session.target_module; updated_time = ts)
        send_comm_msg!(ctx, jsonrpc_result(id, JInspect.to_wire_dict(snap)))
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

    if !silent && status == "ok" && value !== nothing &&
       (Base.invokelatest(showable, MIME("image/svg+xml"), value) || Base.invokelatest(showable, MIME("image/png"), value))
        Base.invokelatest(capture_plot!, session.plot_sink, value)
    end

    if !silent
        _emit_variables_event!(session)
    end

    result_text = (status == "ok" && value !== nothing && !endswith(rstrip(code), ";")) ?
        _safe_format_result(value) : ""

    return (
        status = status,
        result_text = result_text,
        error_name = err_name,
        error_value = err_value,
        traceback = traceback,
    )
end

function _handle_data_explorer_open!(
    session::SuperKernelSession,
    comm_id::String,
    data_json::AbstractString,
)
    parsed = parse_jsonrpc_frame(data_json)
    is_err(parsed) && return
    raw_path = get(unwrap(parsed).params, "variable_path", String[])
    # Also support flat payload shape sent by positron-julia comm_open
    title = string(get(unwrap(parsed).params, "title", "Data"))
    isempty(raw_path) && return
    name_sym = Symbol(string(raw_path[1]))
    isdefined(session.target_module, name_sym) || return
    val = getfield(session.target_module, name_sym)
    tv_res = open_table_view(val, title)
    if is_ok(tv_res)
        session.data_explorers[comm_id] = unwrap(tv_res)::TableViewState
    end
end

function _parse_compare_op(op_str::AbstractString)::Symbol
    op_str == "=" && return :eq
    op_str == "!=" && return :neq
    op_str == "<" && return :lt
    op_str == "<=" && return :lte
    op_str == ">" && return :gt
    op_str == ">=" && return :gte
    return :eq
end

function _parse_search_type(search_type_str::AbstractString)::Symbol
    search_type_str == "not_contains" && return :not_contains
    search_type_str == "starts_with" && return :starts_with
    search_type_str == "ends_with" && return :ends_with
    return :search
end

function _parse_row_filter(f)::RowFilterSpec
    col_schema = get(f, "column_schema", nothing)
    col_idx = col_schema isa Dict ?
        Int64(get(col_schema, "column_index", 0)) :
        Int64(get(f, "column_index", 0))
    ft_str = string(get(f, "filter_type", "eq"))
    fparams = get(f, "params", nothing)

    if fparams isa Dict
        if ft_str == "compare"
            op = _parse_compare_op(string(get(fparams, "op", "=")))
            return RowFilterSpec(col_idx, op, string(get(fparams, "value", "")), "", false)
        elseif ft_str == "between" || ft_str == "not_between"
            return RowFilterSpec(
                col_idx,
                Symbol(ft_str),
                string(get(fparams, "left_value", "")),
                string(get(fparams, "right_value", "")),
                false,
            )
        elseif ft_str == "search"
            st = _parse_search_type(string(get(fparams, "search_type", "contains")))
            return RowFilterSpec(
                col_idx,
                st,
                string(get(fparams, "term", "")),
                "",
                Bool(get(fparams, "case_sensitive", false)),
            )
        elseif ft_str == "set_membership"
            raw_vals = get(fparams, "values", Any[])
            vals = String[string(v) for v in raw_vals]
            return RowFilterSpec(col_idx, :set_membership, "", "", false, vals, Bool(get(fparams, "inclusive", true)))
        end
    end

    return RowFilterSpec(
        col_idx,
        Symbol(ft_str),
        string(get(f, "value", "")),
        string(get(f, "right_value", "")),
        Bool(get(f, "case_sensitive", false)),
    )
end

function _handle_data_explorer_msg!(
    session::SuperKernelSession,
    comm_id::String,
    data_json::AbstractString,
    ctx::CommContext,
)
    parsed = parse_jsonrpc_frame(data_json)
    if is_err(parsed)
        send_comm_error!(ctx, nothing, INVALID_PARAMS, "Invalid JSON-RPC payload")
        return
    end
    req = unwrap(parsed)
    method = req.method
    params = req.params
    id = req.id
    view = get(session.data_explorers, comm_id, nothing)
    if view === nothing
        send_comm_error!(ctx, id, INVALID_PARAMS, "Data explorer instance not found")
        return
    end

    if method == "get_state"
        send_comm_msg!(ctx, jsonrpc_result(id, to_state_dict(view)))
    elseif method == "get_schema"
        raw_indices = get(params, "column_indices", Any[])
        col_indices = Int64[Int64(i) for i in raw_indices]
        send_comm_msg!(ctx, jsonrpc_result(id, to_schema_dict(view, col_indices)))
    elseif method == "search_schema"
        raw_filters = get(params, "filters", Any[])
        term = ""
        case_sensitive = false
        for f in raw_filters
            if f isa Dict && string(get(f, "filter_type", "")) == "text_search"
                fp = get(f, "params", nothing)
                if fp isa Dict
                    term = string(get(fp, "term", ""))
                    case_sensitive = Bool(get(fp, "case_sensitive", false))
                end
            end
        end
        sort_order = string(get(params, "sort_order", "original"))
        matches = search_schema(view, term, sort_order; case_sensitive = case_sensitive)
        send_comm_msg!(ctx, jsonrpc_result(id, Dict("matches" => matches)))
    elseif method == "get_data_values"
        raw_cols = get(params, "columns", Any[])
        if isempty(raw_cols)
            send_comm_msg!(ctx, jsonrpc_result(id, Dict("columns" => Any[])))
            return
        end
        col_indices = Int64[Int64(get(c, "column_index", 0)) for c in raw_cols]
        spec = get(raw_cols[1], "spec", nothing)
        page_res = if spec isa Dict && haskey(spec, "indices")
            row_idxs = Int64[Int64(i) for i in spec["indices"]]
            res_p = get_indices_page(view, row_idxs, col_indices)
            is_ok(res_p) ?
                Ok{Dict{String,Any},TableError}(Dict{String,Any}("columns" => unwrap(res_p))) :
                Err{Dict{String,Any},TableError}(unwrap_err(res_p)::TableError)
        else
            first_idx = spec isa Dict ? Int64(get(spec, "first_index", 0)) : Int64(0)
            last_idx = spec isa Dict ? Int64(get(spec, "last_index", 99)) : Int64(99)
            to_data_values_dict(view, first_idx, max(Int64(0), last_idx - first_idx + 1), col_indices)
        end
        if is_ok(page_res)
            send_comm_msg!(ctx, jsonrpc_result(id, unwrap(page_res)))
        else
            send_comm_error!(ctx, id, INVALID_PARAMS, unwrap_err(page_res).message)
        end
    elseif method == "get_row_labels"
        send_comm_msg!(ctx, jsonrpc_result(id, to_row_labels_dict(view)))
    elseif method == "set_column_filters"
        send_comm_msg!(ctx, jsonrpc_result(id, nothing))
    elseif method == "set_sort_columns"
        raw_keys = get(params, "sort_keys", Any[])
        keys = SortKey[
            SortKey(Int64(get(k, "column_index", 0)), Bool(get(k, "ascending", true)))
            for k in raw_keys
        ]
        res = set_sort!(view, keys)
        if is_ok(res)
            send_comm_msg!(ctx, jsonrpc_result(id, nothing))
        else
            send_comm_error!(ctx, id, INVALID_PARAMS, unwrap_err(res).message)
        end
    elseif method == "set_row_filters"
        raw_filters = get(params, "filters", Any[])
        filters = RowFilterSpec[_parse_row_filter(f) for f in raw_filters]
        res = set_filters!(view, filters)
        if is_ok(res)
            send_comm_msg!(ctx, jsonrpc_result(id, to_filter_result_dict(unwrap(res))))
        else
            send_comm_error!(ctx, id, INVALID_PARAMS, unwrap_err(res).message)
        end
    elseif method == "export_data_selection"
        fmt = Symbol(lowercase(string(get(params, "format", "csv"))))
        exp_res = export_selection_delimited(view, fmt)
        if is_ok(exp_res)
            send_comm_msg!(ctx, jsonrpc_result(id, unwrap(exp_res)))
        else
            send_comm_error!(ctx, id, INVALID_PARAMS, unwrap_err(exp_res).message)
        end
    else
        send_comm_error!(ctx, id, METHOD_NOT_FOUND, "Unsupported dataExplorer method: $method")
    end
end

function _handle_plot_msg!(
    session::SuperKernelSession,
    comm_id::String,
    data_json::AbstractString,
    ctx::CommContext,
)
    parsed = parse_jsonrpc_frame(data_json)
    if is_err(parsed)
        send_comm_error!(ctx, nothing, INVALID_PARAMS, "Invalid JSON-RPC payload")
        return
    end
    req = unwrap(parsed)
    method = req.method
    id = req.id
    payload = get(session.plot_comms, comm_id, nothing)
    if payload === nothing
        send_comm_error!(ctx, id, INVALID_PARAMS, "Plot instance not found: $comm_id")
        return
    end

    if method == "get_intrinsic_size"
        send_comm_msg!(ctx, jsonrpc_result(id, nothing))
    elseif method == "render"
        send_comm_msg!(ctx, jsonrpc_result(id, to_plot_result_dict(payload)))
    else
        send_comm_error!(ctx, id, METHOD_NOT_FOUND, "Unsupported plot method: $method")
    end
end

function _flush_plots!(session::SuperKernelSession)
    plots = drain_plots!(session.plot_sink)
    isempty(plots) && return
    pub = session.plot_publish !== nothing ? session.plot_publish : session.last_publish
    sess = !isempty(session.plot_session) ? session.plot_session : session.last_session
    pub === nothing && return

    for p in plots
        session.plot_comms[p.id] = p
        session.comms.open_comms[p.id] = PLOT_TARGET
        send_comm_open!(pub, sess, "{}", PLOT_TARGET, p.id, "{}")
        ctx = CommContext(p.id, PLOT_TARGET, "{}", sess, pub)
        send_comm_event!(ctx, "show", Dict{String,Any}())
    end
end

function _safe_format_result(value)::String
    try
        return Base.invokelatest(sprint, show, MIME("text/plain"), value)
    catch e
        return "<Error showing value of type $(typeof(value)): $(sprint(showerror, e))>"
    end
end

function _register_default_comms!(session::SuperKernelSession)
    register_comm_target!(session.comms, VARIABLES_TARGET, CommHandler(
        (comm_id, data_json, ctx) -> begin
            session.variables_comm_id = comm_id
            session.variables_publish = ctx.publish_fn
            session.variables_session = ctx.session
            _emit_variables_event!(session, ctx)
        end,
        (comm_id, data_json, ctx) -> _handle_variables_msg!(session, data_json, ctx),
        comm_id -> begin
            if comm_id == session.variables_comm_id
                session.variables_comm_id = ""
                session.variables_publish = nothing
            end
        end,
    ))
    register_comm_target!(session.comms, DATA_EXPLORER_TARGET, CommHandler(
        (comm_id, data_json, ctx) -> _handle_data_explorer_open!(session, comm_id, data_json),
        (comm_id, data_json, ctx) -> _handle_data_explorer_msg!(session, comm_id, data_json, ctx),
        comm_id -> delete!(session.data_explorers, comm_id),
    ))
    register_comm_target!(session.comms, PLOT_TARGET, CommHandler(
        (comm_id, data_json, ctx) -> begin
            session.plot_comm_id = comm_id
            session.plot_publish = ctx.publish_fn
            session.plot_session = ctx.session
            _flush_plots!(session)
        end,
        (comm_id, data_json, ctx) -> _handle_plot_msg!(session, comm_id, data_json, ctx),
        comm_id -> begin
            if comm_id == session.plot_comm_id
                session.plot_comm_id = ""
                session.plot_publish = nothing
            end
            delete!(session.plot_comms, comm_id)
        end,
    ))
    return session.comms
end

function make_callbacks(session::SuperKernelSession = SuperKernelSession())::KernelCallbacks
    _register_default_comms!(session)
    return KernelCallbacks(
        (code, silent, emit_stream) -> begin
            res = _execute_in_module(session, code, silent, emit_stream)
            _flush_plots!(session)
            res
        end,
        check_code_complete_with_indent,
        (target, comm_id, data_json, ctx) -> begin
            session.last_publish = ctx.publish_fn
            session.last_session = ctx.session
            route_comm_open!(session.comms, target, comm_id, data_json, ctx)
        end,
        (comm_id, data_json, ctx) -> route_comm_msg!(session.comms, comm_id, data_json, ctx),
        comm_id -> route_comm_close!(session.comms, comm_id),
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

    res = run_kernel(
        unwrap(conn_res),
        make_callbacks(SuperKernelSession(Main));
        spawn_interactive = spawn_interactive,
    )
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
