using StrictCore
using Test
using JInspect

@testset "JInspect" begin
    mod = Module(:InspectFixture)
    Core.eval(mod, quote
        x = 42
        label = "hello"
        nums = [1, 2, 3]
        info = (a = 1, b = "two")
        _hidden = 999
    end)

    @testset "summarize_value exact Positron keys" begin
        spec = summarize_value("x", 42, Int64(100))
        d = to_wire_dict(spec)
        @test d["display_name"] == "x"
        @test d["display_value"] == "42"
        @test d["kind"] == "number"
        @test d["has_children"] == false
        @test d["updated_time"] == 100
        for k in (
            "access_key", "display_name", "display_value", "display_type",
            "type_info", "size", "kind", "length", "has_children",
            "has_viewer", "is_truncated", "updated_time",
        )
            @test haskey(d, k)
        end
    end

    @testset "refresh! and update! deltas" begin
        state = InspectorState()
        r1 = refresh!(state, mod; updated_time = Int64(1))
        @test r1.version == 1
        names1 = [v.display_name for v in r1.variables]
        @test "x" in names1
        @test "label" in names1
        @test "nums" in names1
        @test "info" in names1
        @test !("_hidden" in names1)

        Core.eval(mod, :(x = 43))
        u1 = update!(state, mod; updated_time = Int64(2))
        @test u1.version == 2
        @test [v.display_name for v in u1.assigned] == ["x"]
        @test u1.assigned[1].display_value == "43"
        @test isempty(u1.removed)
    end

    @testset "inspect_path" begin
        res = inspect_path(["info"], mod)
        @test is_ok(res)
        snap = unwrap(res)
        @test snap.length == 2
        @test [c.display_name for c in snap.children] == ["a", "b"]

        arr_res = inspect_path(["nums"], mod)
        @test is_ok(arr_res)
        @test unwrap(arr_res).length == 3

        missing_res = inspect_path(["does_not_exist"], mod)
        @test is_err(missing_res)
        @test unwrap_err(missing_res).code == :not_found

        empty_res = inspect_path(String[], mod)
        @test is_err(empty_res)
        @test unwrap_err(empty_res).code == :empty_path
    end

    @testset "hostile Base.show and bounded preview" begin
        struct HostileShow
            payload::Int64
        end
        Base.show(::IO, ::HostileShow) = error("boom")

        # Warm up once before timing
        spec_warm = summarize_value("bad", HostileShow(1), Int64(1))
        @test occursin("unprintable", spec_warm.display_value)
        @test occursin("boom", spec_warm.display_value)

        t0 = time_ns()
        spec = summarize_value("bad", HostileShow(2), Int64(2))
        elapsed_ms = (time_ns() - t0) / 1e6
        @test elapsed_ms < 5.0
        @test occursin("HostileShow", spec.display_value)

        # Very large string is bounded & truncated cleanly
        huge = repeat("a", 10_000)
        huge_spec = summarize_value("huge", huge, Int64(3))
        @test huge_spec.is_truncated == true
        @test length(huge_spec.display_value) <= 120
    end
end
