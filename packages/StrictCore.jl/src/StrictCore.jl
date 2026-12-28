module StrictCore

export Result, Ok, Err, ValidationError, is_ok, is_err, unwrap, unwrap_err, unwrap_or, map_ok, map_err, and_then
export @strict_struct, var"@try"
export AbstractCapability, ClockCap, WireCap
export LiveFS, SimFS, LiveEnv, SimEnv, LiveClock, SimClock, LiveWire, SimWire
export now_ms, advance!, wire_send!, wire_recv!
export FORBIDDEN_STRICT_CALLS, FORBIDDEN_STRICT_MACROS, FORBIDDEN_STRICT_GLOBALS
export is_forbidden_strict_call, is_forbidden_strict_macro, is_forbidden_strict_global

"""
Single canonical rule tables for `@strict_module` / `--strict-all` checks shared by
Layer 1 (`JLiveLSP.jl`) and Layer 2 (`apps/jcheck`) so they cannot drift.
"""
const FORBIDDEN_STRICT_CALLS = (
    "eval", "Core.eval", "Base.eval",
    "include", "Core.include", "Base.include",
    "include_string", "Core.include_string", "Base.include_string",
    "ccall", "unsafe_load", "unsafe_store!", "unsafe_convert", "unsafe_wrap",
    "open", "Base.open",
    "run", "Base.run",
    "Dates.now",
    "time", "Base.time",
)

const FORBIDDEN_STRICT_MACROS = (
    "ccall", "Base.ccall",
)

const FORBIDDEN_STRICT_GLOBALS = (
    "ENV",
)

@inline function _in_rule_tuple(needle::AbstractString, haystack::Tuple{Vararg{String}})::Bool
    for item in haystack
        item == needle && return true
    end
    return false
end

@inline is_forbidden_strict_call(name::AbstractString)::Bool =
    _in_rule_tuple(name, FORBIDDEN_STRICT_CALLS)
@inline is_forbidden_strict_macro(name::AbstractString)::Bool =
    _in_rule_tuple(name, FORBIDDEN_STRICT_MACROS)
@inline is_forbidden_strict_global(name::AbstractString)::Bool =
    _in_rule_tuple(name, FORBIDDEN_STRICT_GLOBALS)

"""
Typed result container for Blood-style error handling without exception control flow.
"""
abstract type Result{T,E} end

struct Ok{T,E} <: Result{T,E}
    value::T
end

struct Err{T,E} <: Result{T,E}
    error::E
end

"""
Concrete error returned when a `@strict_struct` refinement predicate fails.
"""
struct ValidationError
    field::Symbol
    message::String
end

Ok(value::T) where {T} = Ok{T,Any}(value)
Err(error::E) where {E} = Err{Any,E}(error)

@inline is_ok(::Ok) = true
@inline is_ok(::Err) = false
@inline is_err(::Ok) = false
@inline is_err(::Err) = true

@inline unwrap(r::Ok) = r.value
@inline function unwrap(r::Err)
    error("Called unwrap on Err: $(r.error)")
end

@inline unwrap_err(r::Err) = r.error
@inline function unwrap_err(r::Ok)
    error("Called unwrap_err on Ok: $(r.value)")
end

@inline unwrap_or(r::Ok, default) = r.value
@inline unwrap_or(::Err, default) = default

@inline function map_ok(f, r::Ok{T,E}) where {T,E}
    v = f(r.value)
    return Ok{typeof(v),E}(v)
end
@inline map_ok(f, r::Err{T,E}) where {T,E} = Err{Any,E}(r.error)

@inline map_err(f, r::Ok{T,E}) where {T,E} = r
@inline function map_err(f, r::Err{T,E}) where {T,E}
    e = f(r.error)
    return Err{T,typeof(e)}(e)
end

@inline and_then(f, r::Ok) = f(r.value)
@inline and_then(f, r::Err) = r

"""
Capability marker traits for explicit side-effect injection.
"""
abstract type AbstractCapability end

struct LiveFS <: AbstractCapability end
struct SimFS <: AbstractCapability
    files::Dict{String,String}
end

struct LiveEnv <: AbstractCapability end
struct SimEnv <: AbstractCapability
    vars::Dict{String,String}
end

abstract type ClockCap <: AbstractCapability end
struct LiveClock <: ClockCap end
mutable struct SimClock <: ClockCap
    timestamp_ms::Int64
end

now_ms(::LiveClock)::Int64 = round(Int64, time() * 1000)
now_ms(cap::SimClock)::Int64 = cap.timestamp_ms
function advance!(cap::SimClock, delta_ms::Int64)::Int64
    cap.timestamp_ms += delta_ms
    return cap.timestamp_ms
end

abstract type WireCap <: AbstractCapability end
struct LiveWire <: WireCap end
mutable struct SimWire <: WireCap
    sent::Vector{String}
    inbox::Vector{String}

    SimWire(inbox::Vector{String} = String[]) = new(String[], copy(inbox))
end

function wire_send!(cap::SimWire, payload::String)::Union{Ok{Nothing,String},Err{Nothing,String}}
    push!(cap.sent, payload)
    return Ok{Nothing,String}(nothing)
end

function wire_recv!(cap::SimWire)::Union{Ok{String,Symbol},Err{String,Symbol}}
    isempty(cap.inbox) && return Err{String,Symbol}(:empty)
    return Ok{String,Symbol}(popfirst!(cap.inbox))
end

function _is_forbidden_field_type(typ_expr, mod::Module)::Bool
    typ_expr === :Any && return true
    if typ_expr isa Symbol && isdefined(mod, typ_expr)
        val = getfield(mod, typ_expr)
        if val isa Type
            return val === Any || isabstracttype(val) || !isconcretetype(val)
        end
    end
    return false
end

function _struct_name(header)
    if header isa Symbol
        return header
    elseif header isa Expr && header.head === :<:
        return header.args[1]
    else
        error("@strict_struct unsupported struct header: $(header)")
    end
end

"""
    @strict_struct struct Foo
        x::Int64
        y::String
    end

    @strict_struct struct Port
        number::Int64
        host::String
        @check number (1 <= number <= 65535)
        @check host !isempty(host)
    end

Defines a struct while enforcing that every field has an explicit, concrete type
annotation (no untyped fields, no `Any`, no abstract or `UnionAll` types).

When one or more `@check <field> <predicate>` lines are present, `@strict_struct`
emits an inner constructor that returns `Ok{T,ValidationError}` when all predicates
pass and `Err{T,ValidationError}` on the first failing predicate instead of throwing.
"""
macro strict_struct(ex)
    if !(ex isa Expr && ex.head === :struct)
        error("@strict_struct expects a struct definition")
    end

    is_mut = ex.args[1]
    header = ex.args[2]
    body = ex.args[3]
    sname = _struct_name(header)

    new_body = Any[]
    field_decls = Expr[]
    field_names = Symbol[]
    refinements = Tuple{Symbol,Any}[]

    for item in body.args
        if item isa LineNumberNode
            push!(new_body, item)
            continue
        end

        if item isa Expr && item.head === :macrocall && item.args[1] === Symbol("@check") && length(item.args) == 4
            field_name = item.args[3]
            pred = item.args[4]
            if !(field_name isa Symbol)
                error("@check expects a field name symbol as its first argument, got `$(field_name)`")
            end
            push!(refinements, (field_name, pred))
            continue
        end

        if item isa Symbol
            error("@strict_struct field `$(item)` must have an explicit concrete type annotation")
        elseif item isa Expr && item.head === :(::)
            field_name = item.args[1]
            field_type = item.args[2]
            if _is_forbidden_field_type(field_type, __module__)
                error("@strict_struct field `$(field_name)` cannot have abstract, UnionAll, or Any type `$(field_type)`")
            end
            push!(new_body, item)
            push!(field_decls, item)
            push!(field_names, field_name)
        else
            push!(new_body, item)
        end
    end

    if !isempty(refinements)
        checks = Expr[]
        for (fname, pred) in refinements
            msg = "Refinement failed for field `$(fname)`: $(pred)"
            push!(checks, :(
                $(pred) || return $(Err){$(sname),$(ValidationError)}($(ValidationError)($(QuoteNode(fname)), $(msg)))
            ))
        end
        ctor = Expr(
            :function,
            Expr(:call, sname, field_decls...),
            Expr(
                :block,
                checks...,
                :(return $(Ok){$(sname),$(ValidationError)}(new($(field_names...)))),
            ),
        )
        push!(new_body, ctor)
    end

    return esc(Expr(:struct, is_mut, header, Expr(:block, new_body...)))
end

"""
    @try expr

Unwrap a `Result{T,E}` in the caller's scope without heap allocation on `Ok`.
If `expr` evaluates to `Err`, immediately executes `return` with that `Err`
in the enclosing function. Throws `TypeError` if `expr` is not a `Result`.
"""
macro var"try"(ex)
    tmp = gensym(:try_result)
    return quote
        local $tmp = $(esc(ex))
        if $tmp isa $Ok
            $tmp.value
        elseif $tmp isa $Err
            return $tmp
        else
            $(Core.throw)($(Core.TypeError)(Symbol("@try"), $Result, $tmp))
        end
    end
end

end # module StrictCore
