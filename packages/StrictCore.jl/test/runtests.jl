using Test
using StrictCore

@strict_struct struct SamplePacket
    id::Int64
    name::String
    ok::Bool
end

@strict_struct struct PortSpec
    number::Int64
    host::String
    @check number (1 <= number <= 65535)
    @check host !isempty(host)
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
        @test_throws LoadError @eval @strict_struct struct BadUnionAll
            x::Vector
        end
    end

    @testset "@strict_struct refinements" begin
        @test isconcretetype(ValidationError)
        @test isconcretetype(PortSpec)

        ok_port = PortSpec(8080, "127.0.0.1")
        @test is_ok(ok_port)
        @test unwrap(ok_port).number == 8080
        @test unwrap(ok_port).host == "127.0.0.1"

        bad_port = PortSpec(0, "127.0.0.1")
        @test is_err(bad_port)
        err1 = unwrap_err(bad_port)
        @test err1 isa ValidationError
        @test err1.field == :number

        bad_host = PortSpec(443, "")
        @test is_err(bad_host)
        err2 = unwrap_err(bad_host)
        @test err2 isa ValidationError
        @test err2.field == :host

        @test_throws LoadError @eval @strict_struct struct BadRefinedAny
            x::Any
            @check x x !== nothing
        end
    end

    @testset "Capabilities" begin
        fs = SimFS(Dict("a.jl" => "x = 1"))
        @test fs isa AbstractCapability
        @test fs.files["a.jl"] == "x = 1"
        env = SimEnv(Dict("FOO" => "bar"))
        @test env isa AbstractCapability
        clk = SimClock(1234567890)
        @test clk isa ClockCap
        @test clk isa AbstractCapability
        @test now_ms(clk) == 1234567890
        @test advance!(clk, Int64(250)) == 1234568140
        @test now_ms(clk) == 1234568140
        @test LiveFS() isa AbstractCapability
        @test LiveEnv() isa AbstractCapability
        @test LiveClock() isa ClockCap
        @test LiveClock() isa AbstractCapability
        @test now_ms(LiveClock()) > 0

        @test LiveWire() isa WireCap
        @test LiveWire() isa AbstractCapability
        wire = SimWire(["hello", "world"])
        @test wire isa WireCap
        @test wire isa AbstractCapability
        @test unwrap(wire_recv!(wire)) == "hello"
        @test unwrap(wire_recv!(wire)) == "world"
        r_empty = wire_recv!(wire)
        @test is_err(r_empty)
        @test unwrap_err(r_empty) == :empty
        @test is_ok(wire_send!(wire, "ack"))
        @test wire.sent == ["ack"]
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

    @testset "shared strict rule table" begin
        for name in ("eval", "Base.eval", "Core.eval", "open", "Base.open", "run", "Base.run", "time", "Base.time", "include_string", "Base.include_string", "Dates.now")
            @test is_forbidden_strict_call(name)
        end
        @test !is_forbidden_strict_call("println")
        @test is_forbidden_strict_macro("ccall")
        @test is_forbidden_strict_macro("Base.ccall")
        @test !is_forbidden_strict_macro("strict_struct")
        @test is_forbidden_strict_global("ENV")
        @test !is_forbidden_strict_global("VERSION")
    end
end
