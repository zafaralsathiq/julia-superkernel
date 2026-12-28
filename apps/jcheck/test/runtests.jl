using StrictCore
using Test
using jcheck

@testset "jcheck" begin
    @testset "CLI parsing" begin
        r = parse_cli_args(["--format=json", "--allow-ffi", "--strict-all", "packages/"])
        @test is_ok(r)
        opts = unwrap(r)
        @test opts.format == "json"
        @test opts.allow_ffi == true
        @test opts.strict_all == true
        @test opts.paths == ["packages/"]

        @test is_err(parse_cli_args(String[]))
        @test is_err(parse_cli_args(["--format=xml", "a.jl"]))
        @test is_err(parse_cli_args(["--bogus", "a.jl"]))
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
        @test isempty(check_manifest_toml(manifest, "Manifest.toml"; allow_ffi = true))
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
