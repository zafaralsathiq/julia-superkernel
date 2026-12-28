using Base64
using StrictCore
using Test
using JPlotSink

struct FakeSvgPlot
    markup::String
end
Base.show(io::IO, ::MIME"image/svg+xml", p::FakeSvgPlot) = print(io, p.markup)

struct FakePngPlot
    bytes::Vector{UInt8}
end
Base.show(io::IO, ::MIME"image/png", p::FakePngPlot) = write(io, p.bytes)

struct HostilePlot end
Base.show(::IO, ::MIME"image/svg+xml", ::HostilePlot) = error("boom render")

@testset "JPlotSink" begin
    sink = PlotSink(; width = Int64(640), height = Int64(480))
    @test plot_count(sink) == 0

    r_svg = capture_plot!(sink, FakeSvgPlot("<svg/>"))
    @test is_ok(r_svg)
    p_svg = unwrap(r_svg)
    @test p_svg.mime == "image/svg+xml"
    @test p_svg.data == "<svg/>"
    @test p_svg.width == 640

    raw_png = UInt8[0x89, 0x50, 0x4e, 0x47]
    r_png = capture_plot!(sink, FakePngPlot(raw_png))
    @test is_ok(r_png)
    p_png = unwrap(r_png)
    @test p_png.mime == "image/png"
    @test p_png.data == base64encode(raw_png)
    @test plot_count(sink) == 2

    drained = drain_plots!(sink)
    @test length(drained) == 2
    @test plot_count(sink) == 0
    @test to_wire_dict(drained[1])["mime"] == "image/svg+xml"

    # Positron plot_comm.jl PlotResult always base64-encodes payload bytes
    res_svg = to_plot_result_dict(drained[1])
    @test res_svg["mime_type"] == "image/svg+xml"
    @test res_svg["data"] == base64encode(codeunits("<svg/>"))
    @test res_svg["settings"] === nothing
    res_png = to_plot_result_dict(drained[2])
    @test res_png["mime_type"] == "image/png"
    @test res_png["data"] == base64encode(raw_png)

    # Unsupported MIME returns typed Err
    r_bad = capture_plot!(sink, 42)
    @test is_err(r_bad)
    @test unwrap_err(r_bad).code == :unsupported_mime

    # Hostile show returns typed Err (no silent catch, no crash)
    r_hostile = capture_plot!(sink, HostilePlot())
    @test is_err(r_hostile)
    @test unwrap_err(r_hostile).code == :render_error
    @test occursin("boom render", unwrap_err(r_hostile).message)
end
