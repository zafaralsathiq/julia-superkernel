using StrictCore
using Test
using jcheck

@testset "jcheck" begin
    @testset "CLI parsing" begin
        r = parse_cli_args(["--format=json", "--allow-ffi", "--strict-ffi", "--strict-all", "packages/"])
        @test is_ok(r)
        opts = unwrap(r)
        @test opts.format == "json"
        @test opts.allow_ffi == true
        @test opts.strict_ffi == true
        @test opts.strict_all == true
        @test opts.paths == ["packages/"]

        @test is_err(parse_cli_args(String[]))
        @test is_err(parse_cli_args(["--format=xml", "a.jl"]))
        @test is_err(parse_cli_args(["--bogus", "a.jl"]))

        r_stdin = parse_cli_args(["--stdin", "--strict-ffi"])
        @test is_ok(r_stdin)
        @test unwrap(r_stdin).stdin_mode == true
        @test unwrap(r_stdin).strict_ffi == true
        @test isempty(unwrap(r_stdin).paths)
    end

    @testset "silent_catch and parse_error" begin
        d_empty = check_source("try; foo(); catch; end", "a.jl")
        @test any(d -> d.code == "silent_catch" && d.severity == "error", d_empty)

        d_nothing = check_source("try; foo(); catch e; nothing; end", "a.jl")
        @test any(d -> d.code == "silent_catch", d_nothing)

        d_ok = check_source("try; foo(); catch e; return Err(e); end", "a.jl")
        @test isempty(d_ok)

        d_parse = check_source("x = 1 + )", "bad.jl")
        @test any(d -> d.code == "parse_error", d_parse)
    end

    @testset "opt-in @strict_module vs relaxed Main" begin
        relaxed = "eval(:x)\nCore.eval(Main, :y)\nprintln(ENV[\"HOME\"])"
        @test isempty(check_source(relaxed, "repl.jl"; strict_all = false))

        strict = "@strict_module module M\n  eval(:x)\n  Core.eval(M, :y)\n  x = ENV\n  Dates.now()\nend"
        diags = check_source(strict, "strict.jl"; strict_all = false)
        codes = [d.code for d in diags]
        @test count(==("forbidden_call"), codes) == 4

        loophole = """@strict_module module M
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
"""
        loop_diags = check_source(loophole, "loophole.jl"; strict_all = false)
        @test length(loop_diags) == 8
        @test count(d -> d.code == "forbidden_call" && d.severity == "error", loop_diags) == 6
        @test count(d -> d.code == "silent_catch" && d.severity == "error", loop_diags) == 2
    end

    @testset "Project.toml layer & Manifest.toml FFI rules" begin
        sc = "[deps]\nJSON3 = \"0f8b85d8\"\n"
        @test any(d -> d.code == "strictcore_has_dep", check_project_toml(sc, "repo/packages/StrictCore.jl/Project.toml"))

        brick = "[deps]\nStrictCore = \"8dec87b5\"\nJWire = \"17083278\"\n"
        @test any(d -> d.code == "brick_to_brick_import", check_project_toml(brick, "repo/packages/JInspect.jl/Project.toml"))

        app = "[deps]\nStrictCore = \"8dec87b5\"\nJSON3 = \"0f8b85d8\"\n"
        @test any(d -> d.code == "app_disallowed_dep", check_project_toml(app, "repo/apps/jcheck/Project.toml"))

        manifest = "[[deps.ZeroMQ_jll]]\nversion = \"4.3.6\"\n"
        @test any(d -> d.code == "ffi_dep_disallowed" && d.severity == "warning", check_manifest_toml(manifest, "Manifest.toml"))
        @test any(d -> d.code == "ffi_dep_disallowed" && d.severity == "error", check_manifest_toml(manifest, "Manifest.toml"; strict_ffi = true))
        @test isempty(check_manifest_toml(manifest, "Manifest.toml"; allow_ffi = true, strict_ffi = true))

        proj_ffi = "[deps]\nStrictCore = \"8dec87b5\"\nLibdl = \"8f399da3\"\n"
        @test any(d -> d.code == "ffi_dep_disallowed" && d.severity == "error", check_project_toml(proj_ffi, "repo/packages/JWire.jl/Project.toml"; strict_ffi = true))
    end

    @testset "untyped_result and bare_struct rules" begin
        d_ret = check_source("function f(x)::Result\n  return Ok(x)\nend", "a.jl")
        @test any(d -> d.code == "untyped_result" && d.severity == "error", d_ret)

        d_short = check_source("f(x)::StrictCore.Result = Ok(x)", "a.jl")
        @test any(d -> d.code == "untyped_result" && d.severity == "error", d_short)

        d_where = check_source("function f(x::T)::Result where {T}\n  return Ok(x)\nend", "a.jl")
        @test any(d -> d.code == "untyped_result" && d.severity == "error", d_where)

        d_ok_sig = check_source("function f(r::Result)::Union{Ok{Int64,String},Err{Int64,String}}\n  return Ok{Int64,String}(1)\nend", "a.jl")
        @test isempty(d_ok_sig)

        d_bare_warn = check_source("struct Plain\n  x::Int64\nend", "a.jl")
        @test any(d -> d.code == "bare_struct" && d.severity == "warning", d_bare_warn)

        d_bare_err = check_source("@strict_module module M\n  mutable struct Plain\n    x::Int64\n  end\nend", "a.jl")
        @test any(d -> d.code == "bare_struct" && d.severity == "error", d_bare_err)

        d_strict_ok = check_source("@strict_struct struct Good\n  x::Int64\nend\nStrictCore.@strict_struct struct AlsoGood\n  y::String\nend", "a.jl"; strict_all = true)
        @test isempty(d_strict_ok)
    end

    @testset "JSON escaping" begin
        rep = CheckReport(false, Int64(1), [
            CheckDiagnostic("silent_catch", "error", "a\"b.jl", Int64(3), "bad\n\"msg\""),
        ])
        js = format_json(rep)
        @test occursin("\"ok\":false", js)
        @test occursin("\"files_scanned\":1", js)
        @test occursin("a\\\"b.jl", js)
        @test occursin("bad\\n\\\"msg\\\"", js)
    end
end
