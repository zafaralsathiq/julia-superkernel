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
end
