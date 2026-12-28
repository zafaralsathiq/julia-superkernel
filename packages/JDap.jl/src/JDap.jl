module JDap

using StrictCore

export DapError, BreakpointSpec, StackFrameSpec, DapSession
export try_dap, set_breakpoints!, clear_breakpoints!, list_breakpoints
export push_frame!, pop_frame!, current_frames, pause!, continue!, is_paused
export to_breakpoint_dict, to_stack_frame_dict

@strict_struct struct DapError
    code::Symbol
    message::String
end

@strict_struct struct BreakpointSpec
    id::Int64
    file::String
    line::Int64
    condition::String
    verified::Bool
end

@strict_struct struct StackFrameSpec
    id::Int64
    name::String
    file::String
    line::Int64
    column::Int64
end

@strict_struct mutable struct DapSession
    breakpoints::Dict{String,Vector{BreakpointSpec}}
    frames::Vector{StackFrameSpec}
    next_bp_id::Int64
    next_frame_id::Int64
    paused::Bool
    stop_reason::String

    DapSession() = new(
        Dict{String,Vector{BreakpointSpec}}(),
        StackFrameSpec[],
        Int64(0),
        Int64(0),
        false,
        "",
    )
end

"""
Single outer exception adapter for DAP adapter calls.
Returns concrete `Union{Ok{T,DapError},Err{T,DapError}}` (no untyped `::Result`, no silent `catch`).
"""
function try_dap(
    f,
    ::Type{T},
    code::Symbol = :dap_error,
)::Union{Ok{T,DapError},Err{T,DapError}} where {T}
    try
        return Ok{T,DapError}(f())
    catch e
        return Err{T,DapError}(DapError(code, sprint(showerror, e)))
    end
end

function set_breakpoints!(
    session::DapSession,
    file::AbstractString,
    lines::Vector{Int64};
    conditions::Vector{String} = String[],
)::Union{Ok{Vector{BreakpointSpec},DapError},Err{Vector{BreakpointSpec},DapError}}
    if isempty(file)
        return Err{Vector{BreakpointSpec},DapError}(DapError(:invalid_file, "Breakpoint file path cannot be empty"))
    end
    for ln in lines
        if ln < 1
            return Err{Vector{BreakpointSpec},DapError}(DapError(:invalid_line, "Breakpoint line must be >= 1 (got $ln)"))
        end
    end
    if !isempty(conditions) && length(conditions) != length(lines)
        return Err{Vector{BreakpointSpec},DapError}(DapError(:invalid_conditions, "Conditions length must match lines length"))
    end

    fpath = String(file)
    bps = BreakpointSpec[]
    for i in eachindex(lines)
        session.next_bp_id += 1
        cond = isempty(conditions) ? "" : conditions[i]
        push!(bps, BreakpointSpec(session.next_bp_id, fpath, lines[i], cond, true))
    end
    session.breakpoints[fpath] = bps
    return Ok{Vector{BreakpointSpec},DapError}(copy(bps))
end

function clear_breakpoints!(session::DapSession, file::AbstractString)::Int64
    fpath = String(file)
    existing = pop!(session.breakpoints, fpath, BreakpointSpec[])
    return Int64(length(existing))
end

function list_breakpoints(session::DapSession, file::AbstractString = "")::Vector{BreakpointSpec}
    if !isempty(file)
        return copy(get(session.breakpoints, String(file), BreakpointSpec[]))
    end
    out = BreakpointSpec[]
    for k in sort!(collect(keys(session.breakpoints)))
        append!(out, session.breakpoints[k])
    end
    return out
end

function push_frame!(
    session::DapSession,
    name::AbstractString,
    file::AbstractString,
    line::Int64,
    column::Int64 = Int64(1),
)::StackFrameSpec
    session.next_frame_id += 1
    frame = StackFrameSpec(session.next_frame_id, String(name), String(file), line, column)
    pushfirst!(session.frames, frame)
    return frame
end

function pop_frame!(session::DapSession)::Union{Ok{StackFrameSpec,DapError},Err{StackFrameSpec,DapError}}
    isempty(session.frames) && return Err{StackFrameSpec,DapError}(DapError(:empty_stack, "No active stack frames"))
    return Ok{StackFrameSpec,DapError}(popfirst!(session.frames))
end

current_frames(session::DapSession)::Vector{StackFrameSpec} = copy(session.frames)

function pause!(session::DapSession, reason::AbstractString = "breakpoint")
    session.paused = true
    session.stop_reason = String(reason)
    return session
end

function continue!(session::DapSession)
    session.paused = false
    session.stop_reason = ""
    return session
end

is_paused(session::DapSession)::Bool = session.paused

function to_breakpoint_dict(bp::BreakpointSpec)::Dict{String,Any}
    return Dict{String,Any}(
        "id" => bp.id,
        "verified" => bp.verified,
        "line" => bp.line,
        "source" => Dict{String,Any}("path" => bp.file),
        "condition" => bp.condition,
    )
end

function to_stack_frame_dict(frame::StackFrameSpec)::Dict{String,Any}
    return Dict{String,Any}(
        "id" => frame.id,
        "name" => frame.name,
        "source" => Dict{String,Any}("path" => frame.file),
        "line" => frame.line,
        "column" => frame.column,
    )
end

end # module JDap
