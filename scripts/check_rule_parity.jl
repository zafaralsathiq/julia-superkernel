#!/usr/bin/env julia
# Verifies exact AST rule ontology parity between:
#   - apps/jcheck/build/bin/jcheck (Layer 2 standalone CLI)
#   - packages/JLiveLSP.jl         (Layer 1 in-session keystroke checker)
#
# Asserts both emit identical sorted (code, severity, line) tuples on the same
# Julia snippets in both relaxed (Main) and --strict-all modes.

using JLiveLSP
using JWire
const JSON3 = JWire.JSON3

const ROOT = normpath(joinpath(@__DIR__, ".."))
const JCHECK_BIN = joinpath(ROOT, "apps", "jcheck", "build", "bin", "jcheck")

const CASES = [
    (
        name = "all_rules_relaxed",
        strict_all = false,
        source = """
        struct PlainBox
            x::Int64
        end
        function bad_ret(x)::Result
            return Ok(x)
        end
        try
            foo()
        catch e
            nothing
        end
        eval(:ok_in_main)
        @strict_module module M
            eval(:x)
            Core.eval(M, :y)
            x = ENV
            Dates.now()
            mutable struct InnerBare
                a::Int64
            end
            @strict_struct struct Good
                y::Int64
            end
        end
        """,
    ),
    (
        name = "strict_all_forbidden_and_clean",
        strict_all = true,
        source = """
        @strict_struct struct Clean
            v::Int64
        end
        open("/tmp/x")
        time()
        Base.include(Main, "a.jl")
        """,
    ),
    (
        name = "parse_error",
        strict_all = false,
        source = "x = 1 + )\n",
    ),
    (
        name = "loophole_cases",
        strict_all = false,
        source = """
        @strict_module module M
            Base.open("/etc/passwd")
            Base.run(`ls`)
            Base.time()
            Base.eval(:x)
            @ccall strlen("abc"::Cstring)::Csize_t
            include_string(M, "1+1")
            try
                foo()
            catch e
                _ = nothing
            end
            try
                foo()
            catch e
                x = 1
                nothing
            end
        end
        """,
    ),
]

function run_jcheck(path::String, strict_all::Bool)
    args = String["--format=json"]
    strict_all && push!(args, "--strict-all")
    push!(args, path)
    raw = read(Cmd(`$JCHECK_BIN $args`; ignorestatus = true), String)
    obj = JSON3.read(raw)
    return sort!(Tuple{String,String,Int64}[
        (String(d.code), String(d.severity), Int64(d.line))
        for d in obj.diagnostics
    ])
end

function run_jlivelsp(source::String, strict_all::Bool)
    diags = check_keystroke(source; strict_all = strict_all)
    return sort!(Tuple{String,String,Int64}[
        (d.code, d.severity, d.line)
        for d in diags
    ])
end

isfile(JCHECK_BIN) || error("Missing jcheck binary at $JCHECK_BIN; run scripts/build_phase3_clis.sh first")

ok = true
mktempdir() do dir
    for c in CASES
        path = joinpath(dir, "$(c.name).jl")
        write(path, c.source)
        jc = run_jcheck(path, c.strict_all)
        ls = run_jlivelsp(c.source, c.strict_all)
        if jc != ls
            println(stderr, "PARITY MISMATCH in $(c.name) (strict_all=$(c.strict_all)):")
            println(stderr, "  jcheck:   ", jc)
            println(stderr, "  JLiveLSP: ", ls)
            ok = false
        else
            println("parity ok: $(c.name) ($(length(jc)) diagnostics)")
        end
    end
end

ok || exit(1)
println("Rule ontology parity gate passed: jcheck == JLiveLSP")
