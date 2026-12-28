module jcheck

using StrictCore

const JS = Base.JuliaSyntax

# shortcut: Julia 1.12.7 Base.JuliaSyntax.parse_block omits `where {F<:Function}`, causing juliac --trim=safe error on parse_block_inner
function Base.JuliaSyntax.parse_block(ps::JS.ParseState, down::F, mark = JS.position(ps)) where {F <: Function}
    JS.parse_block_inner(ps, down)
    JS.emit(ps, mark, JS.K"block")
end

export CheckDiagnostic, CheckOptions, CheckReport
export parse_cli_args, check_source, check_project_toml, check_manifest_toml, check_path, format_json, format_text

# Pure checker logic (passes `jcheck --strict-all` with zero bypasses)
include("core.jl")

# Thin CLI shell boundary (`open("/dev/stdin", "r")` as concrete IOStream for juliac --trim=safe)
function _stdin_loop_typed!(io::IOStream, opts::CheckOptions)
    while !eof(io)
        line = String(strip(readline(io)))
        isempty(line) && continue
        req_opts = CheckOptions("json", opts.allow_ffi, opts.strict_ffi, opts.strict_all, false, [line])
        rep_res = check_path(req_opts)
        if is_ok(rep_res)
            println(Core.stdout, format_json(unwrap(rep_res)::CheckReport))
        else
            buf = IOBuffer()
            write(buf, "{\"ok\":false,\"files_scanned\":0,\"diagnostics\":[{\"code\":\"io_error\",\"severity\":\"error\",\"file\":")
            _json_escape!(buf, line)
            write(buf, ",\"line\":0,\"message\":")
            _json_escape!(buf, unwrap_err(rep_res))
            write(buf, "}]}")
            println(Core.stdout, String(take!(buf)))
        end
        flush(Core.stdout)
    end
end

function _run_stdin_loop!(opts::CheckOptions)::Cint
    io = open("/dev/stdin", "r")
    try
        _stdin_loop_typed!(io, opts)
    finally
        close(io)
    end
    return Cint(0)
end

function (@main)(args::Vector{String})::Cint
    opts_res = parse_cli_args(args)
    if is_err(opts_res)
        println(Core.stderr, unwrap_err(opts_res))
        return Cint(1)
    end
    opts = unwrap(opts_res)::CheckOptions
    if opts.stdin_mode
        return _run_stdin_loop!(opts)
    end
    rep_res = check_path(opts)
    if is_err(rep_res)
        println(Core.stderr, unwrap_err(rep_res))
        return Cint(1)
    end
    report = unwrap(rep_res)::CheckReport
    if opts.format == "json"
        println(Core.stdout, format_json(report))
    else
        println(Core.stdout, format_text(report))
    end
    return report.ok ? Cint(0) : Cint(1)
end

end # module jcheck
