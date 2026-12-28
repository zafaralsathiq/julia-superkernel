using Test
using StrictCore

@strict_struct struct SamplePacket
    id::Int64
    name::String
    ok::Bool
end

@testset "StrictCore" begin
    @testset "Result ok/err" begin
        r_ok = Ok(42)
        @test is_ok(r_ok)
        @test !is_err(r_ok)
        @test unwrap(r_ok) == 42
        @test unwrap_or(r_ok, 0) == 42
        @test unwrap(map_ok(x -> x + 1, r_ok)) == 43
        @test unwrap(and_then(x -> Ok(string(x)), r_ok)) == "42"

        r_err = Err("boom")
        @test !is_ok(r_err)
        @test is_err(r_err)
        @test unwrap_err(r_err) == "boom"
        @test unwrap_or(r_err, 99) == 99
        @test is_err(map_ok(x -> x + 1, r_err))
        @test unwrap_err(map_err(uppercase, r_err)) == "BOOM"
        @test is_err(and_then(x -> Ok(x), r_err))
    end

    @testset "@strict_struct" begin
        pkt = SamplePacket(1, "hello", true)
        @test pkt.id == 1
        @test pkt.name == "hello"
        @test pkt.ok == true
        @test isconcretetype(SamplePacket)

        @test_throws LoadError @eval @strict_struct struct BadUntyped
            x
        end
        @test_throws LoadError @eval @strict_struct struct BadAny
            x::Any
        end
        @test_throws LoadError @eval @strict_struct struct BadAbstract
            x::Integer
        end
    end

    @testset "Capabilities" begin
        fs = SimFS(Dict("a.jl" => "x = 1"))
        @test fs isa AbstractCapability
        @test fs.files["a.jl"] == "x = 1"
        env = SimEnv(Dict("FOO" => "bar"))
        @test env isa AbstractCapability
        clk = SimClock(1234567890)
        @test clk isa AbstractCapability
        @test clk.timestamp_ms == 1234567890
        @test LiveFS() isa AbstractCapability
        @test LiveEnv() isa AbstractCapability
        @test LiveClock() isa AbstractCapability
    end

    @testset "@try macro" begin
        function try_unwrap_ok(flag::Bool)::Union{Ok{Int64,String},Err{Int64,String}}
            r = flag ? Ok{Int64,String}(42) : Err{Int64,String}("boom")
            v = @try r
            return Ok{Int64,String}(v + 1)
        end

        function try_early_return(flag::Bool, ran_after::Base.RefValue{Bool})
            r = flag ? Ok{Int64,String}(10) : Err{Int64,String}("stop")
            v = @try r
            ran_after[] = true
            return Ok{Int64,String}(v * 2)
        end

        function try_eval_once(counter::Base.RefValue{Int64})
            fetch() = (counter[] += 1; Ok{Int64,String}(7))
            return Ok{Int64,String}((@try fetch()) + 3)
        end

        function try_shadowed_locals(flag::Bool)
            r = "caller_r"
            res = "caller_res"
            tmp = "caller_tmp"
            val = "caller_val"
            try_result = "caller_try_result"
            Ok = "shadowed_Ok"
            Err = "shadowed_Err"
            Result = "shadowed_Result"
            is_ok = x -> false
            throw = x -> error("shadowed throw called")
            TypeError = "shadowed_TypeError"
            input = flag ? StrictCore.Ok{Int64,String}(9) : StrictCore.Err{Int64,String}("err")
            got = @try input
            return (got, r, res, tmp, val, try_result, Ok, Err, Result, is_ok(1), throw, TypeError)
        end

        function try_non_result(x)
            return @try x
        end

        # Ok path and zero-allocation check (warm up first)
        @test unwrap(try_unwrap_ok(true)) == 43
        @test (@allocated try_unwrap_ok(true)) == 0

        # Err path short-circuits before subsequent statements
        ran_after = Ref(false)
        res_err = try_early_return(false, ran_after)
        @test is_err(res_err)
        @test unwrap_err(res_err) == "stop"
        @test !ran_after[]

        ran_after_ok = Ref(false)
        res_ok = try_early_return(true, ran_after_ok)
        @test unwrap(res_ok) == 20
        @test ran_after_ok[]

        # Expression is evaluated exactly once
        calls = Ref(0)
        @test unwrap(try_eval_once(calls)) == 10
        @test calls[] == 1

        # Hygiene with shadowed locals
        shadow_ok = try_shadowed_locals(true)
        @test shadow_ok[1] == 9
        @test shadow_ok[2:6] == ("caller_r", "caller_res", "caller_tmp", "caller_val", "caller_try_result")
        @test shadow_ok[7:9] == ("shadowed_Ok", "shadowed_Err", "shadowed_Result")
        @test shadow_ok[10] == false
        @test shadow_ok[12] == "shadowed_TypeError"

        shadow_err = try_shadowed_locals(false)
        @test is_err(shadow_err)
        @test unwrap_err(shadow_err) == "err"

        # Non-Result throws TypeError
        @test_throws TypeError try_non_result(42)
    end
end
