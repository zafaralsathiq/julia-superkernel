module StrictCore

export Result, Ok, Err, is_ok, is_err, unwrap, unwrap_err, unwrap_or, map_ok, map_err, and_then
export @strict_struct, var"@try"
export AbstractCapability, LiveFS, SimFS, LiveEnv, SimEnv, LiveClock, SimClock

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

struct LiveClock <: AbstractCapability end
struct SimClock <: AbstractCapability
    timestamp_ms::Int64
end

function _is_forbidden_field_type(typ_expr, mod::Module)::Bool
    typ_expr === :Any && return true
    if typ_expr isa Symbol && isdefined(mod, typ_expr)
        val = getfield(mod, typ_expr)
        if val isa Type
            return val === Any || isabstracttype(val)
        end
    end
    return false
end

"""
    @strict_struct struct Foo
        x::Int64
        y::String
    end

Defines a struct while enforcing that every field has an explicit, concrete type
annotation (no untyped fields, no `Any`, no known abstract types).
"""
macro strict_struct(ex)
    if !(ex isa Expr && ex.head === :struct)
        error("@strict_struct expects a struct definition")
    end

    body = ex.args[3]
    for item in body.args
        item isa LineNumberNode && continue
        if item isa Symbol
            error("@strict_struct field `$(item)` must have an explicit concrete type annotation")
        elseif item isa Expr && item.head === :(::)
            field_name = item.args[1]
            field_type = item.args[2]
            if _is_forbidden_field_type(field_type, __module__)
                error("@strict_struct field `$(field_name)` cannot have abstract or Any type `$(field_type)`")
            end
        end
    end

    return esc(ex)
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
