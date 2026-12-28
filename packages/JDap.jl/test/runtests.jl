using StrictCore
using Test
using JDap

@testset "JDap" begin
    session = DapSession()

    @testset "breakpoint lifecycle and validation" begin
        r1 = set_breakpoints!(session, "/tmp/demo.jl", Int64[10, 25]; conditions = ["x > 0", ""])
        @test is_ok(r1)
        bps = unwrap(r1)
        @test length(bps) == 2
        @test bps[1].line == 10
        @test bps[1].condition == "x > 0"
        @test bps[1].verified == true

        d = to_breakpoint_dict(bps[1])
        @test d["id"] == bps[1].id
        @test d["line"] == 10
        @test d["source"]["path"] == "/tmp/demo.jl"

        @test length(list_breakpoints(session, "/tmp/demo.jl")) == 2
        @test length(list_breakpoints(session)) == 2
        @test clear_breakpoints!(session, "/tmp/demo.jl") == 2
        @test isempty(list_breakpoints(session))

        @test unwrap_err(set_breakpoints!(session, "", Int64[1])).code == :invalid_file
        @test unwrap_err(set_breakpoints!(session, "/tmp/demo.jl", Int64[0])).code == :invalid_line
        @test unwrap_err(set_breakpoints!(session, "/tmp/demo.jl", Int64[1, 2]; conditions = ["a"])).code == :invalid_conditions
    end

    @testset "stack frames and pause/continue state" begin
        @test !is_paused(session)
        pause!(session, "breakpoint")
        @test is_paused(session)
        @test session.stop_reason == "breakpoint"

        f1 = push_frame!(session, "main", "/tmp/demo.jl", Int64(10))
        f2 = push_frame!(session, "helper", "/tmp/demo.jl", Int64(22), Int64(5))
        frames = current_frames(session)
        @test [f.name for f in frames] == ["helper", "main"]

        fd = to_stack_frame_dict(f2)
        @test fd["name"] == "helper"
        @test fd["line"] == 22
        @test fd["column"] == 5

        popped = pop_frame!(session)
        @test is_ok(popped) && unwrap(popped).id == f2.id
        @test is_ok(pop_frame!(session))
        @test unwrap_err(pop_frame!(session)).code == :empty_stack

        continue!(session)
        @test !is_paused(session)
        @test session.stop_reason == ""
    end

    @testset "single outer exception edge (DapError)" begin
        r_ok = try_dap(Int64, :eval_err) do
            Int64(42)
        end
        @test is_ok(r_ok) && unwrap(r_ok) == 42

        r_err = try_dap(Int64, :eval_err) do
            error("dap boom")
        end
        @test r_err isa Err{Int64,DapError}
        @test unwrap_err(r_err).code == :eval_err
        @test occursin("dap boom", unwrap_err(r_err).message)
    end
end
