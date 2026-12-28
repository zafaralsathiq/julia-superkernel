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

    @testset "Main exclusions and lazy drill-down" begin
        filter_mod = Module(:FilterFixture)
        Core.eval(filter_mod, :(module SubMod end))
        Core.eval(filter_mod, :(struct Box; alpha::Int64; beta::String; end))
        Core.eval(filter_mod, :(user_dict = Dict("k1" => [10, 20], "k2" => 30)))
        Core.eval(filter_mod, :(user_vec = [[1, 2], [3, 4]]))
        Core.eval(filter_mod, :(user_box = Box(7, "hi")))
        Core.eval(filter_mod, :(_priv = 1))

        names_out = [v.display_name for v in collect_variables(filter_mod)]
        @test "user_dict" in names_out
        @test "user_vec" in names_out
        @test "user_box" in names_out
        @test !("SubMod" in names_out)
        @test !("_priv" in names_out)
        @test !("eval" in names_out)
        @test !("include" in names_out)

        # Lazy drill-down into Dict, Vector (bracketed & bare index), and struct
        r_dict = inspect_path(["user_dict"], filter_mod)
        @test r_dict isa Ok{InspectedSnapshot,InspectError}
        @test unwrap(r_dict).length == 2

        r_nested = inspect_path(["user_vec", "[2]"], filter_mod)
        @test is_ok(r_nested)
        @test [c.display_value for c in unwrap(r_nested).children] == ["3", "4"]

        r_box = inspect_path(["user_box"], filter_mod)
        @test is_ok(r_box)
        @test [c.display_name for c in unwrap(r_box).children] == ["alpha", "beta"]
    end

    @testset "golden Positron fixtures contract" begin
        fixtures_dir = joinpath(@__DIR__, "..", "..", "..", "fixtures", "positron")
        scalar_fixture = read(joinpath(fixtures_dir, "variables.update.scalar.json"), String)
        table_fixture = read(joinpath(fixtures_dir, "variables.update.dataframe.json"), String)

        # Scalar x = 42 matches live fixture (length == 1, size == 8, kind == "number")
        spec_x = summarize_value("x", Int64(42), Int64(1798445138099))
        dx = to_wire_dict(spec_x)
        @test dx["length"] == 1
        @test dx["size"] == 8
        @test dx["kind"] == "number"
        @test dx["has_children"] == false
        @test dx["has_viewer"] == false
        @test occursin("\"length\":1", scalar_fixture)
        @test occursin("\"display_type\":\"Int64\"", scalar_fixture)

        # Mock DataFrame-shaped table matches live fixture format
        struct FakeDataFrame
            nrows::Int64
            ncols::Int64
        end
        Base.size(d::FakeDataFrame) = (d.nrows, d.ncols)
        Base.names(::FakeDataFrame) = ["a", "b"]

        spec_df = summarize_value("df", FakeDataFrame(5, 2), Int64(1798445179670))
        ddf = to_wire_dict(spec_df)
        @test ddf["kind"] == "table"
        @test ddf["length"] == 5
        @test ddf["has_children"] == true
        @test ddf["has_viewer"] == true
        @test ddf["display_type"] == "FakeDataFrame [5 x 2]"
        @test ddf["display_value"] == "[5 rows x 2 columns] FakeDataFrame"
        @test occursin("\"kind\":\"table\"", table_fixture)
        @test occursin("\"has_viewer\":true", table_fixture)
        @test occursin("\"display_value\":\"[5 rows x 2 columns] DataFrame\"", table_fixture)
    end
end
