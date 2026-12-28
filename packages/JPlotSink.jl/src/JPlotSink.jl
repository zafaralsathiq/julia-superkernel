module JPlotSink

using Base64
using StrictCore

export PlotError, PlotPayload, PlotSink
export try_plot, capture_plot!, drain_plots!, plot_count, to_plot_result_dict

const DEFAULT_WIDTH = Int64(800)
const DEFAULT_HEIGHT = Int64(600)
const SUPPORTED_MIMES = (
    MIME("image/svg+xml"),
    MIME("image/png"),
    MIME("text/html"),
)

@strict_struct struct PlotError
    code::Symbol
    message::String
end

@strict_struct struct PlotPayload
    id::String
    mime::String
    data::String
    width::Int64
    height::Int64
end

mutable struct PlotSink <: AbstractDisplay
    queue::Vector{PlotPayload}
    next_id::Int64
    width::Int64
    height::Int64

    PlotSink(; width::Int64 = DEFAULT_WIDTH, height::Int64 = DEFAULT_HEIGHT) =
        new(PlotPayload[], Int64(0), width, height)
end

"""
Single outer exception adapter for calling user-defined `Base.show(io, mime, x)`.
Converts thrown exceptions into typed `Err(PlotError)` values (no silent `catch`).
"""
function try_plot(f, ::Type{T}, code::Symbol = :render_error)::Union{Ok{T,PlotError},Err{T,PlotError}} where {T}
    try
        return Ok{T,PlotError}(f())
    catch e
        return Err{T,PlotError}(PlotError(code, sprint(showerror, e)))
    end
end

function try_plot(f, code::Symbol = :render_error)::Union{Ok{Any,PlotError},Err{Any,PlotError}}
    try
        return Ok{Any,PlotError}(f())
    catch e
        return Err{Any,PlotError}(PlotError(code, sprint(showerror, e)))
    end
end

function _render_mime(mime::MIME, x)::Union{Ok{String,PlotError},Err{String,PlotError}}
    return try_plot(String, :render_error) do
        io = IOBuffer()
        show(io, mime, x)
        raw = take!(io)
        mime === MIME("image/png") ? base64encode(raw) : String(raw)
    end
end

"""
Capture `x` into `sink.queue` using the richest supported MIME (`image/svg+xml`, `image/png`, `text/html`).
Returns `Union{Ok{PlotPayload,PlotError},Err{PlotPayload,PlotError}}`.
"""
function capture_plot!(
    sink::PlotSink,
    x,
)::Union{Ok{PlotPayload,PlotError},Err{PlotPayload,PlotError}}
    for mime in SUPPORTED_MIMES
        if showable(mime, x)
            rendered = _render_mime(mime, x)
            if is_err(rendered)
                return Err{PlotPayload,PlotError}(unwrap_err(rendered)::PlotError)
            end
            sink.next_id += 1
            payload = PlotPayload(
                "plot-$(sink.next_id)",
                string(mime),
                unwrap(rendered)::String,
                sink.width,
                sink.height,
            )
            push!(sink.queue, payload)
            return Ok{PlotPayload,PlotError}(payload)
        end
    end
    return Err{PlotPayload,PlotError}(
        PlotError(:unsupported_mime, "Object of type $(typeof(x)) is not showable as SVG, PNG, or HTML"),
    )
end

function Base.display(sink::PlotSink, x)
    res = capture_plot!(sink, x)
    is_err(res) && throw(MethodError(display, (sink, x)))
    return nothing
end

function Base.display(sink::PlotSink, m::MIME, x)
    (m in SUPPORTED_MIMES && showable(m, x)) || throw(MethodError(display, (sink, m, x)))
    rendered = _render_mime(m, x)
    is_err(rendered) && throw(MethodError(display, (sink, m, x)))
    sink.next_id += 1
    push!(sink.queue, PlotPayload("plot-$(sink.next_id)", string(m), unwrap(rendered)::String, sink.width, sink.height))
    return nothing
end

function drain_plots!(sink::PlotSink)::Vector{PlotPayload}
    out = copy(sink.queue)
    empty!(sink.queue)
    return out
end

plot_count(sink::PlotSink)::Int64 = Int64(length(sink.queue))

"""
Return a Positron `PlotResult` wire dictionary matching `plot_comm.jl`:
`data` is always base64-encoded bytes (including SVG/HTML), `mime_type` is the MIME string.
"""
function to_plot_result_dict(p::PlotPayload)::Dict{String,Any}
    b64 = p.mime == "image/png" ? p.data : base64encode(codeunits(p.data))
    return Dict{String,Any}(
        "data" => b64,
        "mime_type" => p.mime,
        "settings" => nothing,
    )
end

end # module JPlotSink
