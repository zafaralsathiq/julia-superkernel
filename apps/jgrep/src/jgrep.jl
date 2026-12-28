module jgrep

using StrictCore

const JS = Base.JuliaSyntax

# shortcut: Julia 1.12.7 Base.JuliaSyntax.parse_block omits `where {F<:Function}`, causing juliac --trim=safe error on parse_block_inner
function Base.JuliaSyntax.parse_block(ps::JS.ParseState, down::F, mark = JS.position(ps)) where {F <: Function}
    JS.parse_block_inner(ps, down)
    JS.emit(ps, mark, JS.K"block")
end

export GrepOptions, GrepMatch, GrepReport
export parse_cli_args, grep_source, grep_paths, format_json, format_text

const VALID_KINDS = ("any", "fn", "function", "struct", "macro", "call", "import")

@strict_struct struct GrepOptions
    kind::String
    format::String
    pattern::String
    paths::Vector{String}
end

@strict_struct struct GrepMatch
    file::String
    line::Int64
    kind::String
    text::String
end

@strict_struct struct GrepReport
    files_scanned::Int64
    matches::Vector{GrepMatch}
end

function _in_tuple(needle::String, haystack::Tuple{Vararg{String}})::Bool
    for item in haystack
        item == needle && return true
    end
    return false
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

function parse_cli_args(args::Vector{String})::Union{Ok{GrepOptions,String},Err{GrepOptions,String}}
    kind = "any"
    format = "text"
    positionals = String[]

    i = 1
    while i <= length(args)
        arg = args[i]
        if startswith(arg, "--kind=")
            val = String(SubString(arg, 8))
            if !_in_tuple(val, VALID_KINDS)
                return Err{GrepOptions,String}("Invalid --kind: $val")
            end
            kind = val == "function" ? "fn" : val
        elseif startswith(arg, "--format=")
            val = String(SubString(arg, 10))
            if val != "text" && val != "json"
                return Err{GrepOptions,String}("Invalid --format: $val")
            end
            format = val
        elseif startswith(arg, "-")
            return Err{GrepOptions,String}("Unknown flag: $arg")
        else
            push!(positionals, arg)
        end
        i += 1
    end

    if length(positionals) < 2
        return Err{GrepOptions,String}("Usage: jgrep [--kind=any|fn|struct|macro|call|import] [--format=text|json] <pattern> <path>...")
    end
    pattern = positionals[1]
    paths = positionals[2:end]
    return Ok{GrepOptions,String}(GrepOptions(kind, format, pattern, paths))
end

function _src_str(node::JS.SyntaxNode)::String
    return String(strip(JS.sourcetext(node)))
end

function _children(node::JS.SyntaxNode)::Vector{JS.SyntaxNode}
    cs = JS.children(node)
    return cs === nothing ? JS.SyntaxNode[] : cs
end

function _head_name(node::JS.SyntaxNode)::String
    k = JS.kind(node)
    if k === JS.K"Identifier" || k === JS.K"MacroName"
        return _src_str(node)
    elseif k === JS.K"."
        cs = _children(node)
        if length(cs) == 2
            left = _head_name(cs[1])
            right = _head_name(cs[2])
            if !isempty(left) && !isempty(right)
                return string(left, ".", right)
            end
        end
    elseif k === JS.K"curly" || k === JS.K"<:" || k === JS.K"where" || k === JS.K"call" || k === JS.K"::"
        cs = _children(node)
        !isempty(cs) && return _head_name(cs[1])
    end
    return ""
end

function _walk_grep!(
    node::JS.SyntaxNode,
    file::String,
    kind_filter::String,
    pattern::String,
    matches::Vector{GrepMatch},
)
    k = JS.kind(node)
    line = Int64(JS.source_line(node))
    cs = _children(node)

    if (kind_filter == "fn" || kind_filter == "any") && k === JS.K"function" && !isempty(cs)
        name = _head_name(cs[1])
        if !isempty(name) && occursin(pattern, name)
            push!(matches, GrepMatch(file, line, "fn", name))
        end
    elseif (kind_filter == "struct" || kind_filter == "any") && k === JS.K"struct" && !isempty(cs)
        name = _head_name(cs[1])
        if !isempty(name) && occursin(pattern, name)
            push!(matches, GrepMatch(file, line, "struct", name))
        end
    elseif (kind_filter == "macro" || kind_filter == "any") && k === JS.K"macro" && !isempty(cs)
        name = _head_name(cs[1])
        if !isempty(name) && occursin(pattern, name)
            push!(matches, GrepMatch(file, line, "macro", name))
        end
    elseif (kind_filter == "call" || kind_filter == "any") && (k === JS.K"call" || k === JS.K"macrocall") && !isempty(cs)
        name = _head_name(cs[1])
        if !isempty(name) && occursin(pattern, name)
            push!(matches, GrepMatch(file, line, "call", name))
        end
    elseif (kind_filter == "import" || kind_filter == "any") && k === JS.K"importpath"
        name = _src_str(node)
        if !isempty(name) && occursin(pattern, name)
            push!(matches, GrepMatch(file, line, "import", name))
        end
    elseif kind_filter == "any" && (k === JS.K"Identifier" || k === JS.K"String")
        txt = _src_str(node)
        if !isempty(txt) && occursin(pattern, txt)
            lbl = k === JS.K"String" ? "string" : "ident"
            push!(matches, GrepMatch(file, line, lbl, txt))
        end
    end

    raw_cs = JS.children(node)
    if raw_cs !== nothing
        for child in raw_cs
            _walk_grep!(child, file, kind_filter, pattern, matches)
        end
    end
end

function grep_source(
    source::String,
    file::String,
    pattern::String;
    kind::String = "any",
)::Vector{GrepMatch}
    matches = GrepMatch[]
    norm_kind = kind == "function" ? "fn" : kind
    root = JS.parseall(JS.SyntaxNode, source; ignore_errors = true)
    _walk_grep!(root, file, norm_kind, pattern, matches)
    return matches
end

function _collect_jl_files!(path::String, out::Vector{String})
    if isfile(path)
        endswith(path, ".jl") && push!(out, path)
        return
    elseif isdir(path)
        base = basename(path)
        (base == ".git" || base == "build" || base == "node_modules") && return
        res = _try_list_dir(path)
        is_err(res) && return
        entries = unwrap(res)::Vector{String}
        sort!(entries)
        for entry in entries
            _collect_jl_files!(entry, out)
        end
    end
end

function grep_paths(opts::GrepOptions)::Union{Ok{GrepReport,String},Err{GrepReport,String}}
    files = String[]
    for p in opts.paths
        if !ispath(p)
            return Err{GrepReport,String}("Path not found: $p")
        end
        _collect_jl_files!(p, files)
    end
    matches = GrepMatch[]
    for f in files
        raw_res = _try_read_file(f)
        if is_err(raw_res)
            return Err{GrepReport,String}("Failed to read $f: $(unwrap_err(raw_res))")
        end
        append!(matches, grep_source(unwrap(raw_res)::String, f, opts.pattern; kind = opts.kind))
    end
    return Ok{GrepReport,String}(GrepReport(Int64(length(files)), matches))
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

function format_json(report::GrepReport)::String
    io = IOBuffer()
    write(io, "{\"matches\":[")
    for i in eachindex(report.matches)
        i > 1 && write(io, ',')
        m = report.matches[i]
        write(io, "{\"file\":")
        _json_escape!(io, m.file)
        write(io, ",\"line\":")
        print(io, m.line)
        write(io, ",\"kind\":")
        _json_escape!(io, m.kind)
        write(io, ",\"text\":")
        _json_escape!(io, m.text)
        write(io, '}')
    end
    write(io, "],\"files_scanned\":")
    print(io, report.files_scanned)
    write(io, '}')
    return String(take!(io))
end

function format_text(report::GrepReport)::String
    io = IOBuffer()
    for i in eachindex(report.matches)
        i > 1 && write(io, '\n')
        m = report.matches[i]
        write(io, m.file)
        write(io, ':')
        print(io, m.line)
        write(io, ':')
        write(io, m.kind)
        write(io, ':')
        write(io, m.text)
    end
    return String(take!(io))
end

function (@main)(args::Vector{String})::Cint
    opts_res = parse_cli_args(args)
    if is_err(opts_res)
        println(Core.stderr, unwrap_err(opts_res))
        return Cint(2)
    end
    opts = unwrap(opts_res)::GrepOptions
    rep_res = grep_paths(opts)
    if is_err(rep_res)
        println(Core.stderr, unwrap_err(rep_res))
        return Cint(2)
    end
    report = unwrap(rep_res)::GrepReport
    if opts.format == "json"
        println(Core.stdout, format_json(report))
    elseif !isempty(report.matches)
        println(Core.stdout, format_text(report))
    end
    return isempty(report.matches) ? Cint(1) : Cint(0)
end

end # module jgrep
