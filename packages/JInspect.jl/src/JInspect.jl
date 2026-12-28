module JInspect

using StrictCore

export InspectError, VariableSpec, VariableListSnapshot, InspectedSnapshot, UpdateSnapshot
export InspectorState, summarize_value, collect_variables, refresh!, update!, resolve_path, inspect_path
export to_wire_dict

const MAX_DISPLAY_CHARS = 120
const MAX_PREVIEW_BYTES = 512
const MAX_CHILDREN = 100
const SKIP_NAMES = Set{Symbol}([:Base, :Core, :Main, :ans, :err, :eval, :include])

@strict_struct struct InspectError
    code::Symbol
    message::String
end

@strict_struct struct VariableSpec
    access_key::String
    display_name::String
    display_value::String
    display_type::String
    type_info::String
    size::Int64
    kind::String
    length::Int64
    has_children::Bool
    has_viewer::Bool
    is_truncated::Bool
    updated_time::Int64
end

@strict_struct struct VariableListSnapshot
    variables::Vector{VariableSpec}
    length::Int64
    version::Int64
end

@strict_struct struct InspectedSnapshot
    children::Vector{VariableSpec}
    length::Int64
end

@strict_struct struct UpdateSnapshot
    assigned::Vector{VariableSpec}
    unevaluated::Vector{VariableSpec}
    removed::Vector{String}
    version::Int64
end

mutable struct InspectorState
    version::Int64
    last_snapshot::Dict{String,VariableSpec}

    InspectorState() = new(0, Dict{String,VariableSpec}())
end

function _truncate(s::String, limit::Int = MAX_DISPLAY_CHARS)::Tuple{String,Bool}
    length(s) <= limit && return (s, false)
    return (first(s, limit - 3) * "...", true)
end

"""
Single outer exception adapter for calling user-defined `Base.show`, `summarysize`,
and `length` on arbitrary objects in `Main`. Converts thrown exceptions into typed
`Err(InspectError(code, msg))` values instead of silent `catch` blocks.
"""
function try_inspect(f, ::Type{T}, code::Symbol = :inspect_error)::Union{Ok{T,InspectError},Err{T,InspectError}} where {T}
    try
        return Ok{T,InspectError}(f())
    catch e
        return Err{T,InspectError}(InspectError(code, sprint(showerror, e)))
    end
end

function try_inspect(f, code::Symbol = :inspect_error)::Union{Ok{Any,InspectError},Err{Any,InspectError}}
    try
        return Ok{Any,InspectError}(f())
    catch e
        return Err{Any,InspectError}(InspectError(code, sprint(showerror, e)))
    end
end

function _safe_repr(val)::String
    res = try_inspect(String, :show_error) do
        io = IOBuffer(; maxsize = MAX_PREVIEW_BYTES)
        ctx = IOContext(io, :limit => true, :compact => true, :displaysize => (1, MAX_DISPLAY_CHARS))
        show(ctx, val)
        replace(String(take!(io)), r"\s+" => " ")
    end
    if is_ok(res)
        return unwrap(res)
    end
    err_msg = unwrap_err(res).message
    short_err, _ = _truncate(replace(err_msg, r"\s+" => " "), 60)
    return "<unprintable $(typeof(val)): $(short_err)>"
end

function _safe_size(val)::Int64
    res = try_inspect(Int64, :size_error) do
        Int64(Base.summarysize(val))
    end
    return is_ok(res) ? unwrap(res) : Int64(0)
end

function _safe_length(val)::Int64
    res = try_inspect(Int64, :length_error) do
        if val isa AbstractString
            return Int64(length(val))
        elseif val isa Union{AbstractArray,Tuple,AbstractDict,AbstractSet,NamedTuple}
            return Int64(length(val))
        elseif val === nothing || val === missing
            return Int64(0)
        end
        # Live Positron reports length=1 for scalars such as Int64
        return Int64(1)
    end
    return is_ok(res) ? unwrap(res) : Int64(0)
end

function _table_dims(val)::Union{Tuple{Int64,Int64},Nothing}
    tname = string(typeof(val))
    if occursin("DataFrame", tname) || (hasmethod(size, Tuple{typeof(val)}) && hasmethod(propertynames, Tuple{typeof(val)}) && hasmethod(names, Tuple{typeof(val)}))
        res = try_inspect(Union{Tuple{Int64,Int64},Nothing}, :table_dims_error) do
            sz = size(val)
            sz isa Tuple{Integer,Integer} ? (Int64(sz[1]), Int64(sz[2])) : nothing
        end
        if is_ok(res)
            dims = unwrap(res)
            dims !== nothing && return dims
        end
    end
    return nothing
end

function _classify_kind(val)::String
    if val === nothing || val === missing
        return "empty"
    elseif val isa Bool
        return "boolean"
    elseif val isa Number
        return "number"
    elseif val isa AbstractString || val isa Symbol || val isa Char
        return "string"
    elseif val isa Vector{UInt8}
        return "bytes"
    elseif val isa Function
        return "function"
    elseif val isa Type
        return "class"
    elseif val isa AbstractDict
        return "map"
    elseif val isa Union{AbstractArray,Tuple,AbstractSet,NamedTuple}
        return "collection"
    elseif _table_dims(val) !== nothing
        return "table"
    else
        return "other"
    end
end

function _has_children(val)::Bool
    val isa Union{AbstractDict,NamedTuple,Tuple} && return !isempty(val)
    val isa AbstractArray && return !isempty(val)
    val isa Union{Number,Bool,AbstractString,Symbol,Char,Nothing,Missing,Function,Module,Type} && return false
    return fieldcount(typeof(val)) > 0
end

function summarize_value(name::AbstractString, val, updated_time::Int64 = Int64(0))::VariableSpec
    t = string(typeof(val))
    dims = (val isa Union{AbstractArray,Tuple,AbstractDict,AbstractSet,NamedTuple,Number,Bool,AbstractString,Symbol,Char,Nothing,Missing,Function,Module,Type}) ? nothing : _table_dims(val)
    if dims !== nothing
        nrows, ncols = dims
        disp_val, is_trunc = _truncate("[$(nrows) rows x $(ncols) columns] $(t)")
        return VariableSpec(
            String(name),
            String(name),
            disp_val,
            "$(t) [$(nrows) x $(ncols)]",
            t,
            _safe_size(val),
            "table",
            nrows,
            true,
            true,
            is_trunc,
            updated_time,
        )
    end
    raw_val = _safe_repr(val)
    disp_val, is_trunc = _truncate(raw_val)
    kind = _classify_kind(val)
    return VariableSpec(
        String(name),
        String(name),
        disp_val,
        t,
        t,
        _safe_size(val),
        kind,
        _safe_length(val),
        _has_children(val),
        false,
        is_trunc,
        updated_time,
    )
end

function _should_skip(mod::Module, name::Symbol)::Bool
    name in SKIP_NAMES && return true
    s = String(name)
    startswith(s, "#") && return true
    startswith(s, "_") && return true
    isdefined(mod, name) || return true
    val = getfield(mod, name)
    val isa Module && return true
    return false
end

function collect_variables(mod::Module = Main; updated_time::Int64 = Int64(0))::Vector{VariableSpec}
    vars = VariableSpec[]
    for name in sort!(collect(names(mod; all = true, imported = false)))
        _should_skip(mod, name) && continue
        res = try_inspect(VariableSpec, :binding_error) do
            val = getfield(mod, name)
            summarize_value(String(name), val, updated_time)
        end
        if is_ok(res)
            push!(vars, unwrap(res))
        end
    end
    return vars
end

function refresh!(state::InspectorState, mod::Module = Main; updated_time::Int64 = Int64(0))::VariableListSnapshot
    vars = collect_variables(mod; updated_time = updated_time)
    state.version += 1
    state.last_snapshot = Dict(v.display_name => v for v in vars)
    return VariableListSnapshot(vars, Int64(length(vars)), state.version)
end

function update!(state::InspectorState, mod::Module = Main; updated_time::Int64 = Int64(0))::UpdateSnapshot
    vars = collect_variables(mod; updated_time = updated_time)
    new_map = Dict(v.display_name => v for v in vars)
    assigned = VariableSpec[]
    removed = String[]

    for v in vars
        prev = get(state.last_snapshot, v.display_name, nothing)
        if prev === nothing || prev.display_value != v.display_value || prev.display_type != v.display_type || prev.size != v.size
            push!(assigned, v)
        end
    end
    for old_name in keys(state.last_snapshot)
        if !haskey(new_map, old_name)
            push!(removed, old_name)
        end
    end
    sort!(removed)

    state.version += 1
    state.last_snapshot = new_map
    return UpdateSnapshot(assigned, VariableSpec[], removed, state.version)
end

function resolve_path(
    path::Vector{String},
    mod::Module = Main,
)::Union{Ok{Any,InspectError},Err{Any,InspectError}}
    isempty(path) && return Err{Any,InspectError}(InspectError(:empty_path, "Empty variable path"))
    root_sym = Symbol(path[1])
    if !isdefined(mod, root_sym)
        return Err{Any,InspectError}(InspectError(:not_found, "Variable '$(path[1])' not found"))
    end
    current = getfield(mod, root_sym)
    for step in path[2:end]
        if current isa AbstractDict
            if haskey(current, step)
                current = current[step]
            elseif haskey(current, Symbol(step))
                current = current[Symbol(step)]
            else
                return Err{Any,InspectError}(InspectError(:not_found, "Key '$step' not found"))
            end
        elseif current isa NamedTuple
            sym = Symbol(step)
            hasproperty(current, sym) || return Err{Any,InspectError}(InspectError(:not_found, "Field '$step' not found"))
            current = getproperty(current, sym)
        elseif current isa Union{AbstractArray,Tuple}
            cleaned = (startswith(step, "[") && endswith(step, "]")) ? step[2:(end - 1)] : step
            idx = tryparse(Int, cleaned)
            (idx === nothing || idx < 1 || idx > length(current)) &&
                return Err{Any,InspectError}(InspectError(:not_found, "Index '$step' out of bounds"))
            current = current[idx]
        else
            sym = Symbol(step)
            if hasproperty(current, sym)
                current = getproperty(current, sym)
            else
                return Err{Any,InspectError}(InspectError(:not_found, "Property '$step' not found"))
            end
        end
    end
    return Ok{Any,InspectError}(current)
end

function inspect_path(
    path::Vector{String},
    mod::Module = Main;
    updated_time::Int64 = Int64(0),
)::Union{Ok{InspectedSnapshot,InspectError},Err{InspectedSnapshot,InspectError}}
    val_res = resolve_path(path, mod)
    if is_err(val_res)
        return Err{InspectedSnapshot,InspectError}(unwrap_err(val_res))
    end
    val = unwrap(val_res)
    children = VariableSpec[]

    if val isa AbstractDict
        for (k, v) in Iterators.take(pairs(val), MAX_CHILDREN)
            push!(children, summarize_value(string(k), v, updated_time))
        end
    elseif val isa NamedTuple
        for k in Iterators.take(keys(val), MAX_CHILDREN)
            push!(children, summarize_value(String(k), getproperty(val, k), updated_time))
        end
    elseif val isa Union{AbstractArray,Tuple}
        for i in 1:min(length(val), MAX_CHILDREN)
            push!(children, summarize_value("[$i]", val[i], updated_time))
        end
    elseif !(val isa Union{Number,Bool,AbstractString,Symbol,Char,Nothing,Missing,Function,Module,Type})
        for f in Iterators.take(fieldnames(typeof(val)), MAX_CHILDREN)
            if isdefined(val, f)
                push!(children, summarize_value(String(f), getfield(val, f), updated_time))
            end
        end
    end

    return Ok{InspectedSnapshot,InspectError}(InspectedSnapshot(children, Int64(length(children))))
end

function to_wire_dict(v::VariableSpec)::Dict{String,Any}
    return Dict{String,Any}(
        "access_key" => v.access_key,
        "display_name" => v.display_name,
        "display_value" => v.display_value,
        "display_type" => v.display_type,
        "type_info" => v.type_info,
        "size" => v.size,
        "kind" => v.kind,
        "length" => v.length,
        "has_children" => v.has_children,
        "has_viewer" => v.has_viewer,
        "is_truncated" => v.is_truncated,
        "updated_time" => v.updated_time,
    )
end

function to_wire_dict(snap::VariableListSnapshot)::Dict{String,Any}
    return Dict{String,Any}(
        "variables" => [to_wire_dict(v) for v in snap.variables],
        "length" => snap.length,
        "version" => snap.version,
    )
end

function to_wire_dict(snap::InspectedSnapshot)::Dict{String,Any}
    return Dict{String,Any}(
        "children" => [to_wire_dict(v) for v in snap.children],
        "length" => snap.length,
    )
end

function to_wire_dict(snap::UpdateSnapshot)::Dict{String,Any}
    return Dict{String,Any}(
        "assigned" => [to_wire_dict(v) for v in snap.assigned],
        "unevaluated" => [to_wire_dict(v) for v in snap.unevaluated],
        "removed" => snap.removed,
        "version" => snap.version,
    )
end

end # module JInspect
