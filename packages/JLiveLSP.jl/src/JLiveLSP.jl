module JLiveLSP

using StrictCore
using Tables

const JS = Base.JuliaSyntax

export LspError, CompletionItem, LiveDiagnostic
export try_lsp, complete_symbols, complete_table_columns, check_keystroke
export to_completion_dict, to_diagnostic_dict

@strict_struct struct LspError
    code::Symbol
    message::String
end

@strict_struct struct CompletionItem
    label::String
    kind::String
    detail::String
end

@strict_struct struct LiveDiagnostic
    code::String
    severity::String
    line::Int64
    column::Int64
    message::String
end

"""
Single outer exception adapter for third-party `Tables.jl` and live reflection calls.
Returns concrete `Union{Ok{T,LspError},Err{T,LspError}}` (no untyped `::Result`, no silent `catch`).
"""
function try_lsp(
    f,
    ::Type{T},
    code::Symbol = :lsp_error,
)::Union{Ok{T,LspError},Err{T,LspError}} where {T}
    try
        return Ok{T,LspError}(f())
    catch e
        return Err{T,LspError}(LspError(code, sprint(showerror, e)))
    end
end

function _binding_kind(val)::String
    val isa Function && return "function"
    val isa Module && return "module"
    val isa Type && return "type"
    return "variable"
end

function _should_skip_name(name::Symbol)::Bool
    s = String(name)
    return startswith(s, "#") || startswith(s, "_")
end

function _matches_prefix(label::String, prefix::String)::Bool
    isempty(prefix) && return true
    return startswith(lowercase(label), lowercase(prefix))
end

"""
Return matching `Tables.jl` column completions for `tbl`.
"""
function complete_table_columns(
    tbl,
    prefix::AbstractString = "",
)::Union{Ok{Vector{CompletionItem},LspError},Err{Vector{CompletionItem},LspError}}
    if !Tables.istable(tbl)
        return Err{Vector{CompletionItem},LspError}(
            LspError(:not_a_table, "Value of type $(typeof(tbl)) does not implement Tables.jl"),
        )
    end
    pref = String(prefix)
    return try_lsp(Vector{CompletionItem}, :table_schema_error) do
        items = CompletionItem[]
        sch = Tables.schema(tbl)
        if sch !== nothing
            for (name, typ) in zip(sch.names, sch.types)
                label = String(name)
                if _matches_prefix(label, pref)
                    push!(items, CompletionItem(label, "column", string(typ)))
                end
            end
        else
            for name in Tables.columnnames(tbl)
                label = String(name)
                if _matches_prefix(label, pref)
                    push!(items, CompletionItem(label, "column", "column"))
                end
            end
        end
        items
    end
end

function _complete_member(obj, member_prefix::String)::Vector{CompletionItem}
    items = CompletionItem[]
    seen = Set{String}()

    if Tables.istable(obj)
        col_res = complete_table_columns(obj, member_prefix)
        if is_ok(col_res)
            for item in unwrap(col_res)
                push!(items, item)
                push!(seen, item.label)
            end
        end
    end

    prop_res = try_lsp(Vector{CompletionItem}, :property_error) do
        out = CompletionItem[]
        for prop in propertynames(obj)
            label = String(prop)
            if !(label in seen) && _matches_prefix(label, member_prefix)
                push!(out, CompletionItem(label, "property", string(typeof(obj))))
            end
        end
        out
    end
    if is_ok(prop_res)
        append!(items, unwrap(prop_res))
    end
    sort!(items; by = i -> i.label)
    return items
end

"""
Complete live bindings in `mod`, or `propertynames` + `Tables.jl` columns when `prefix` contains `.`.
"""
function complete_symbols(
    mod::Module,
    prefix::AbstractString = "",
)::Vector{CompletionItem}
    pref = String(prefix)
    dot_idx = findlast('.', pref)
    if dot_idx !== nothing
        recv_name = String(SubString(pref, 1, prevind(pref, dot_idx)))
        member_pref = dot_idx < lastindex(pref) ? String(SubString(pref, nextind(pref, dot_idx))) : ""
        recv_sym = Symbol(recv_name)
        isdefined(mod, recv_sym) || return CompletionItem[]
        obj_res = try_lsp(Any, :binding_error) do
            getfield(mod, recv_sym)
        end
        is_err(obj_res) && return CompletionItem[]
        return _complete_member(unwrap(obj_res), member_pref)
    end

    items = CompletionItem[]
    for name in sort!(collect(names(mod; all = true, imported = false)))
        _should_skip_name(name) && continue
        label = String(name)
        _matches_prefix(label, pref) || continue
        isdefined(mod, name) || continue
        item_res = try_lsp(CompletionItem, :binding_error) do
            val = getfield(mod, name)
            CompletionItem(label, _binding_kind(val), string(typeof(val)))
        end
        if is_ok(item_res)
            push!(items, unwrap(item_res))
        end
    end
    return items
end

function _src_str(node::JS.SyntaxNode)::String
    return String(strip(JS.sourcetext(node)))
end

function _children(node::JS.SyntaxNode)::Vector{JS.SyntaxNode}
    cs = JS.children(node)
    return cs === nothing ? JS.SyntaxNode[] : cs
end

function _is_swallow_stmt(stmt::JS.SyntaxNode)::Bool
    k = JS.kind(stmt)
    if k === JS.K"Identifier"
        return _src_str(stmt) == "nothing"
    elseif k === JS.K"string"
        return isempty(_children(stmt))
    elseif k === JS.K"String"
        s = _src_str(stmt)
        return s == "\"\"" || s == "''"
    elseif k === JS.K"tuple"
        return isempty(_children(stmt))
    elseif k === JS.K"="
        cs = _children(stmt)
        return length(cs) == 2 && JS.kind(cs[1]) === JS.K"Identifier" && _src_str(cs[1]) == "_"
    end
    return false
end

function _is_silent_catch_body(body_stmts::Vector{JS.SyntaxNode})::Bool
    isempty(body_stmts) && return true
    return _is_swallow_stmt(body_stmts[end])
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
    if k === JS.K"Identifier" || k === JS.K"MacroName"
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

function _walk_keystroke!(
    node::JS.SyntaxNode,
    in_strict::Bool,
    diags::Vector{LiveDiagnostic},
    exempt_struct::Bool = false,
)
    k = JS.kind(node)
    line, col = JS.source_location(node)
    ln = Int64(line)
    cl = Int64(col)

    if JS.is_error(node)
        push!(diags, LiveDiagnostic("parse_error", "error", ln, cl, "Syntax error near '$(_src_str(node))'"))
        return
    end

    if k === JS.K"catch"
        cs = _children(node)
        if length(cs) >= 2
            body_stmts = _children(cs[2])
            if _is_silent_catch_body(body_stmts)
                push!(diags, LiveDiagnostic("silent_catch", "error", ln, cl, "Silent catch block drops error"))
            end
        end
    end

    if k === JS.K"::"
        cs = _children(node)
        if length(cs) == 2 && JS.kind(cs[1]) === JS.K"call"
            ret_type = _dotted_name(cs[2])
            if ret_type == "Result" || ret_type == "StrictCore.Result"
                push!(diags, LiveDiagnostic("untyped_result", "error", ln, cl, "Untyped '::$ret_type' return type"))
            end
        end
    end

    next_strict = in_strict || _is_strict_module_call(node)

    if k === JS.K"struct" && !exempt_struct
        push!(diags, LiveDiagnostic("bare_struct", next_strict ? "error" : "warning", ln, cl, "Bare struct without @strict_struct"))
    end

    if next_strict
        if k === JS.K"call"
            cs = _children(node)
            if !isempty(cs)
                target = _dotted_name(cs[1])
                if is_forbidden_strict_call(target)
                    push!(diags, LiveDiagnostic("forbidden_call", "error", ln, cl, "Forbidden call '$target' inside @strict_module"))
                end
            end
        elseif k === JS.K"macrocall"
            cs = _children(node)
            if !isempty(cs)
                target = _dotted_name(cs[1])
                if is_forbidden_strict_macro(target)
                    push!(diags, LiveDiagnostic("forbidden_call", "error", ln, cl, "Forbidden macro '@$target' inside @strict_module"))
                end
            end
        elseif k === JS.K"Identifier" && is_forbidden_strict_global(_src_str(node))
            push!(diags, LiveDiagnostic("forbidden_call", "error", ln, cl, "Forbidden global '$(_src_str(node))' inside @strict_module"))
        end
    end

    child_exempt_struct = _is_strict_struct_call(node)
    cs = JS.children(node)
    if cs !== nothing
        for child in cs
            _walk_keystroke!(child, next_strict, diags, child_exempt_struct)
        end
    end
end

"""
Fast single-pass keystroke AST diagnostic check over `source`.
Designed to run on `:interactive` under 50 ms.
"""
function check_keystroke(
    source::AbstractString;
    strict_all::Bool = false,
)::Vector{LiveDiagnostic}
    diags = LiveDiagnostic[]
    root = JS.parseall(JS.SyntaxNode, String(source); ignore_errors = true)
    _walk_keystroke!(root, strict_all, diags, false)
    return diags
end

function _lsp_completion_kind(kind::String)::Int64
    kind == "function" && return Int64(3)
    kind == "column" && return Int64(5)
    kind == "variable" && return Int64(6)
    kind == "type" && return Int64(7)
    kind == "module" && return Int64(9)
    kind == "property" && return Int64(10)
    return Int64(1)
end

function to_completion_dict(item::CompletionItem)::Dict{String,Any}
    return Dict{String,Any}(
        "label" => item.label,
        "kind" => _lsp_completion_kind(item.kind),
        "detail" => item.detail,
    )
end

function to_diagnostic_dict(d::LiveDiagnostic)::Dict{String,Any}
    line0 = max(Int64(0), d.line - 1)
    col0 = max(Int64(0), d.column - 1)
    return Dict{String,Any}(
        "range" => Dict{String,Any}(
            "start" => Dict{String,Any}("line" => line0, "character" => col0),
            "end" => Dict{String,Any}("line" => line0, "character" => col0 + 1),
        ),
        "severity" => d.severity == "error" ? Int64(1) : Int64(2),
        "code" => d.code,
        "source" => "JLiveLSP",
        "message" => d.message,
    )
end

end # module JLiveLSP
