module trim_smoke

using StrictCore

@strict_struct struct PortCheck
    number::Int64
    host::String
    @check number (1 <= number <= 65535)
    @check host !isempty(host)
end

function exercise_strictcore(flag::Bool)::Union{Ok{Int64,String},Err{Int64,String}}
    r = flag ? Ok{Int64,String}(41) : Err{Int64,String}("err")
    v = @try r
    clk = SimClock(Int64(100))
    ts = advance!(clk, Int64(25))
    return Ok{Int64,String}(v + 1 + ts - 125)
end

function (@main)(args::Vector{String})::Cint
    res = exercise_strictcore(true)
    if !is_ok(res) || unwrap(res) != 42
        println(Core.stderr, "trim_smoke failed: exercise_strictcore")
        return Cint(1)
    end
    p = PortCheck(8080, "127.0.0.1")
    if !is_ok(p)
        println(Core.stderr, "trim_smoke failed: PortCheck ok")
        return Cint(1)
    end
    bad = PortCheck(0, "127.0.0.1")
    if !is_err(bad)
        println(Core.stderr, "trim_smoke failed: PortCheck err")
        return Cint(1)
    end
    println(Core.stdout, "trim_smoke ok")
    return Cint(0)
end

end
