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

const LAYER1_BRICKS = (
    "JWire", "JInspect", "JTableView", "JPlotSink", "JLiveLSP", "JDap",
)

const ALLOWED_APP_DEPS = (
    "StrictCore", "JuliaSyntax",
)

const FORBIDDEN_STRICT_CALLS = (
    "eval", "Core.eval", "include", "Base.include",
    "ccall", "unsafe_load", "unsafe_store!", "unsafe_convert", "unsafe_wrap",
    "open", "run", "Dates.now", "time",
)

@strict_struct struct CheckDiagnostic
    code::String
    severity::String
    file::String
    line::Int64
    message::String
end

@strict_struct struct CheckOptions
    format::String
    allow_ffi::Bool
    strict_ffi::Bool
    strict_all::Bool
    stdin_mode::Bool
    paths::Vector{String}
end

@strict_struct struct CheckReport
    ok::Bool
    files_scanned::Int64
    diagnostics::Vector{CheckDiagnostic}
end

function _io_err_msg(e)::String
    e isa SystemError && return string(e.prefix, " (errno ", e.errnum, ")")
    e isa Base.IOError && return e.msg
    return "io_error"
end

function _try_read_file(path::String)::Union{Ok{String,String},Err{String,String}}
    try
        return Ok{String,String}(read(path, String))
    catch e
        return Err{String,String}(_io_err_msg(e))
    end
end

function _try_list_dir(path::String)::Union{Ok{Vector{String},String},Err{Vector{String},String}}
    try
        entries = readdir(path)
        out = String[]
        for e in entries
            push!(out, joinpath(path, e))
        end
        return Ok{Vector{String},String}(out)
    catch e
        return Err{Vector{String},String}(_io_err_msg(e))
    end
end

function parse_cli_args(args::Vector{String})::Union{Ok{CheckOptions,String},Err{CheckOptions,String}}
    format = "text"
    allow_ffi = false
    strict_ffi = false
    strict_all = false
    stdin_mode = false
    paths = String[]

    i = 1
    while i <= length(args)
        arg = args[i]
        if startswith(arg, "--format=")
            val = String(SubString(arg, 10))
            if val != "text" && val != "json"
                return Err{CheckOptions,String}("Invalid --format value: $val (expected text or json)")
            end
            format = val
        elseif arg == "--format" && i < length(args)
            i += 1
            val = args[i]
            if val != "text" && val != "json"
                return Err{CheckOptions,String}("Invalid --format value: $val (expected text or json)")
            end
            format = val
        elseif arg == "--allow-ffi"
            allow_ffi = true
        elseif arg == "--strict-ffi"
            strict_ffi = true
        elseif arg == "--strict-all"
            strict_all = true
        elseif arg == "--stdin"
            stdin_mode = true
        elseif startswith(arg, "-")
            return Err{CheckOptions,String}("Unknown flag: $arg")
        else
            push!(paths, arg)
        end
        i += 1
    end

    if !stdin_mode && isempty(paths)
        return Err{CheckOptions,String}("Usage: jcheck [--format=text|json] [--allow-ffi] [--strict-ffi] [--strict-all] [--stdin] <path>...")
    end
    return Ok{CheckOptions,String}(CheckOptions(format, allow_ffi, strict_ffi, strict_all, stdin_mode, paths))
end

function _src_str(node::JS.SyntaxNode)::String
    return String(strip(JS.sourcetext(node)))
end

function _children(node::JS.SyntaxNode)::Vector{JS.SyntaxNode}
    cs = JS.children(node)
    return cs === nothing ? JS.SyntaxNode[] : cs
end

function _is_empty_or_swallow(stmt::JS.SyntaxNode)::Bool
    k = JS.kind(stmt)
    if k === JS.K"Identifier"
        return _src_str(stmt) == "nothing"
    elseif k === JS.K"string"
        cs = _children(stmt)
        return isempty(cs)
    elseif k === JS.K"String"
        s = _src_str(stmt)
        return s == "\"\"" || s == "''"
    elseif k === JS.K"tuple"
        return isempty(_children(stmt))
    end
    return false
end

function _is_strict_module_call(node::JS.SyntaxNode)::Bool
    JS.kind(node) === JS.K"macrocall" || return false
    cs = _children(node)
    isempty(cs) && return false
    name = _src_str(cs[1])
    return name == "strict_module" || name == "@strict_module"
end

function _is_strict_struct_call(node::JS.SyntaxNode)::Bool
    JS.kind(node) === JS.K"macrocall" || return false
    cs = _children(node)
    isempty(cs) && return false
    head = cs[1]
    if JS.kind(head) === JS.K"."
        hcs = _children(head)
        length(hcs) == 2 || return false
        head = hcs[2]
    end
    name = _src_str(head)
    return name == "strict_struct" || name == "@strict_struct"
end

function _dotted_name(node::JS.SyntaxNode)::String
    k = JS.kind(node)
    if k === JS.K"Identifier"
        return _src_str(node)
    elseif k === JS.K"."
        cs = _children(node)
        if length(cs) == 2
            left = _dotted_name(cs[1])
            right = _dotted_name(cs[2])
            if !isempty(left) && !isempty(right)
                return string(left, ".", right)
            end
        end
    end
    return ""
end

function _in_tuple(needle::String, haystack::Tuple{Vararg{String}})::Bool
    for item in haystack
        item == needle && return true
    end
    return false
end

function _walk_julia!(
    node::JS.SyntaxNode,
    file::String,
    in_strict::Bool,
    diags::Vector{CheckDiagnostic},
    exempt_struct::Bool = false,
)
    k = JS.kind(node)
    line = Int64(JS.source_line(node))

    if JS.is_error(node)
        push!(diags, CheckDiagnostic(
            "parse_error",
            "error",
            file,
            line,
            "Syntax error near '$(_src_str(node))'",
        ))
        return
    end

    if k === JS.K"catch"
        cs = _children(node)
        if length(cs) >= 2
            body_stmts = _children(cs[2])
            if isempty(body_stmts) || (length(body_stmts) == 1 && _is_empty_or_swallow(body_stmts[1]))
                push!(diags, CheckDiagnostic(
                    "silent_catch",
                    "error",
                    file,
                    line,
                    "Silent catch block drops error (effects.md L47)",
                ))
            end
        end
    end

    if k === JS.K"::"
        cs = _children(node)
        if length(cs) == 2 && JS.kind(cs[1]) === JS.K"call"
            ret_type = _dotted_name(cs[2])
            if ret_type == "Result" || ret_type == "StrictCore.Result"
                push!(diags, CheckDiagnostic(
                    "untyped_result",
                    "error",
                    file,
                    line,
                    "Untyped '::$ret_type' return type (use concrete Union{Ok{T,E},Err{T,E}})",
                ))
            end
        end
    end

    next_strict = in_strict || _is_strict_module_call(node)

    if k === JS.K"struct" && !exempt_struct
        push!(diags, CheckDiagnostic(
            "bare_struct",
            next_strict ? "error" : "warning",
            file,
            line,
            "Bare struct without @strict_struct",
        ))
    end

    if next_strict
        if k === JS.K"call"
            cs = _children(node)
            if !isempty(cs)
                target = _dotted_name(cs[1])
                if _in_tuple(target, FORBIDDEN_STRICT_CALLS)
                    push!(diags, CheckDiagnostic(
                        "forbidden_call",
                        "error",
                        file,
                        line,
                        "Forbidden call '$target' inside @strict_module",
                    ))
                end
            end
        elseif k === JS.K"Identifier"
            if _src_str(node) == "ENV"
                push!(diags, CheckDiagnostic(
                    "forbidden_call",
                    "error",
                    file,
                    line,
                    "Forbidden global 'ENV' inside @strict_module",
                ))
            end
        end
    end

    child_exempt_struct = _is_strict_struct_call(node)
    cs = JS.children(node)
    if cs !== nothing
        for child in cs
            _walk_julia!(child, file, next_strict, diags, child_exempt_struct)
        end
    end
end

function check_source(
    source::String,
    file::String;
    strict_all::Bool = false,
)::Vector{CheckDiagnostic}
    diags = CheckDiagnostic[]
    root = JS.parseall(JS.SyntaxNode, source; ignore_errors = true)
    _walk_julia!(root, file, strict_all, diags)
    return diags
end

function _strip_comment(line::AbstractString)::String
    in_quotes = false
    io = IOBuffer()
    for ch in line
        if ch == '"'
            in_quotes = !in_quotes
        elseif ch == '#' && !in_quotes
            break
        end
        write(io, ch)
    end
    return String(strip(String(take!(io))))
end

function _extract_toml_key(line::String)::String
    idx = findfirst('=', line)
    idx === nothing && return ""
    return String(strip(SubString(line, 1, prevind(line, idx))))
end

function _package_dir_name(path::String)::String
    dir = dirname(path)
    return String(basename(dir))
end

function check_project_toml(
    content::String,
    file::String;
    allow_ffi::Bool = false,
    strict_ffi::Bool = false,
)::Vector{CheckDiagnostic}
    diags = CheckDiagnostic[]
    norm = replace(file, '\\' => '/')
    pkg_dir = _package_dir_name(norm)
    is_strictcore = pkg_dir == "StrictCore.jl"
    is_layer1 = occursin("/packages/", norm) && endswith(pkg_dir, ".jl") &&
        _in_tuple(String(SubString(pkg_dir, 1, length(pkg_dir) - 3)), LAYER1_BRICKS)
    is_app = occursin("/apps/", norm)
    brick_name = is_layer1 ? String(SubString(pkg_dir, 1, length(pkg_dir) - 3)) : ""

    section = ""
    lines = split(content, '\n')
    for (lineno, raw_line) in enumerate(lines)
        cleaned = _strip_comment(raw_line)
        isempty(cleaned) && continue
        if startswith(cleaned, "[") && endswith(cleaned, "]")
            section = String(strip(SubString(cleaned, 2, prevind(cleaned, lastindex(cleaned)))))
            continue
        end
        if section == "deps"
            dep = _extract_toml_key(cleaned)
            isempty(dep) && continue
            ln = Int64(lineno)
            if is_strictcore
                push!(diags, CheckDiagnostic(
                    "strictcore_has_dep",
                    "error",
                    file,
                    ln,
                    "StrictCore.jl must have zero external dependencies (found '$dep')",
                ))
            elseif is_layer1 && dep != brick_name && _in_tuple(dep, LAYER1_BRICKS)
                push!(diags, CheckDiagnostic(
                    "brick_to_brick_import",
                    "error",
                    file,
                    ln,
                    "Layer 1 brick '$brick_name' must not depend on sibling brick '$dep'",
                ))
            elseif is_app && !_in_tuple(dep, ALLOWED_APP_DEPS)
                push!(diags, CheckDiagnostic(
                    "app_disallowed_dep",
                    "error",
                    file,
                    ln,
                    "Layer 2 app must depend only on StrictCore/JuliaSyntax (found '$dep')",
                ))
            end
            if !allow_ffi && (endswith(dep, "_jll") || dep == "Libdl")
                push!(diags, CheckDiagnostic(
                    "ffi_dep_disallowed",
                    strict_ffi ? "error" : "warning",
                    file,
                    ln,
                    "FFI dependency '$dep' requires --allow-ffi (ffi.md L3)",
                ))
            end
        end
    end
    return diags
end

function check_manifest_toml(
    content::String,
    file::String;
    allow_ffi::Bool = false,
    strict_ffi::Bool = false,
)::Vector{CheckDiagnostic}
    diags = CheckDiagnostic[]
    allow_ffi && return diags
    lines = split(content, '\n')
    for (lineno, raw_line) in enumerate(lines)
        cleaned = _strip_comment(raw_line)
        if startswith(cleaned, "[[deps.") && endswith(cleaned, "]]")
            dep = String(strip(SubString(cleaned, 8, prevind(cleaned, lastindex(cleaned), 2))))
            if endswith(dep, "_jll") || dep == "Libdl"
                push!(diags, CheckDiagnostic(
                    "ffi_dep_disallowed",
                    strict_ffi ? "error" : "warning",
                    file,
                    Int64(lineno),
                    "Manifest FFI dependency '$dep' requires --allow-ffi (ffi.md L3)",
                ))
            end
        end
    end
    return diags
end

function _collect_files!(path::String, out::Vector{String})
    if isfile(path)
        base = basename(path)
        if endswith(base, ".jl") || base == "Project.toml" || base == "Manifest.toml"
            push!(out, path)
        end
        return
    elseif isdir(path)
        base = basename(path)
        (base == ".git" || base == "build" || base == "node_modules") && return
        res = _try_list_dir(path)
        is_err(res) && return
        entries = unwrap(res)::Vector{String}
        sort!(entries)
        for entry in entries
            _collect_files!(entry, out)
        end
    end
end

function check_path(opts::CheckOptions)::Union{Ok{CheckReport,String},Err{CheckReport,String}}
    files = String[]
    for p in opts.paths
        if !ispath(p)
            return Err{CheckReport,String}("Path not found: $p")
        end
        _collect_files!(p, files)
    end

    diags = CheckDiagnostic[]
    for f in files
        raw_res = _try_read_file(f)
        if is_err(raw_res)
            return Err{CheckReport,String}("Failed to read $f: $(unwrap_err(raw_res))")
        end
        content = unwrap(raw_res)::String
        base = basename(f)
        if base == "Project.toml"
            append!(diags, check_project_toml(content, f; allow_ffi = opts.allow_ffi, strict_ffi = opts.strict_ffi))
        elseif base == "Manifest.toml"
            append!(diags, check_manifest_toml(content, f; allow_ffi = opts.allow_ffi, strict_ffi = opts.strict_ffi))
        elseif endswith(base, ".jl")
            append!(diags, check_source(content, f; strict_all = opts.strict_all))
        end
    end

    has_error = false
    for d in diags
        if d.severity == "error"
            has_error = true
            break
        end
    end
    return Ok{CheckReport,String}(CheckReport(!has_error, Int64(length(files)), diags))
end

function _json_escape!(io::IOBuffer, s::String)
    write(io, '"')
    for ch in s
        if ch == '"'
            write(io, "\\\"")
        elseif ch == '\\'
            write(io, "\\\\")
        elseif ch == '\n'
            write(io, "\\n")
        elseif ch == '\r'
            write(io, "\\r")
        elseif ch == '\t'
            write(io, "\\t")
        else
            write(io, ch)
        end
    end
    write(io, '"')
end

function format_json(report::CheckReport)::String
    io = IOBuffer()
    write(io, "{\"ok\":")
    write(io, report.ok ? "true" : "false")
    write(io, ",\"files_scanned\":")
    print(io, report.files_scanned)
    write(io, ",\"diagnostics\":[")
    for i in eachindex(report.diagnostics)
        i > 1 && write(io, ',')
        d = report.diagnostics[i]
        write(io, "{\"code\":")
        _json_escape!(io, d.code)
        write(io, ",\"severity\":")
        _json_escape!(io, d.severity)
        write(io, ",\"file\":")
        _json_escape!(io, d.file)
        write(io, ",\"line\":")
        print(io, d.line)
        write(io, ",\"message\":")
        _json_escape!(io, d.message)
        write(io, '}')
    end
    write(io, "]}")
    return String(take!(io))
end

function format_text(report::CheckReport)::String
    io = IOBuffer()
    for d in report.diagnostics
        write(io, d.file)
        write(io, ':')
        print(io, d.line)
        write(io, ": ")
        write(io, d.severity)
        write(io, " [")
        write(io, d.code)
        write(io, "] ")
        write(io, d.message)
        write(io, '\n')
    end
    write(io, report.ok ? "jcheck ok (" : "jcheck failed (")
    print(io, report.files_scanned)
    write(io, " files scanned, ")
    print(io, length(report.diagnostics))
    write(io, " diagnostics)")
    return String(take!(io))
end

function _run_stdin_loop!(opts::CheckOptions)::Cint
    # CLI shell boundary: open /dev/stdin as concrete IOStream to stay trim=safe
    io = Base.open("/dev/stdin", "r")
    try
        _stdin_loop_typed!(io, opts)
    finally
        close(io)
    end
    return Cint(0)
end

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
