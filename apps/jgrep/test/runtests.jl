using StrictCore
using Test
using jgrep

@testset "jgrep" begin
    src = """
    # open_table_view mentioned only in a comment
    using StrictCore
    struct TableViewState
        n::Int64
    end
    macro my_check(x)
        x
    end
    function open_table_view(x)::Int64
        println(x)
        return 1
    end
    """

    @testset "CLI parsing" begin
        r = parse_cli_args(["--kind=function", "--format=json", "open_", "packages/"])
        @test is_ok(r)
        opts = unwrap(r)
        @test opts.kind == "fn"
        @test opts.format == "json"
        @test opts.pattern == "open_"
        @test opts.paths == ["packages/"]

        @test is_err(parse_cli_args(["only_one"]))
        @test is_err(parse_cli_args(["--kind=bogus", "a", "b"]))
    end

    @testset "AST kind filtering and comment skipping" begin
        fns = grep_source(src, "demo.jl", "open_table_view"; kind = "fn")
        @test length(fns) == 1
        @test fns[1].line == 9
        @test fns[1].kind == "fn"

        st = grep_source(src, "demo.jl", "TableView"; kind = "struct")
        @test length(st) == 1
        @test st[1].line == 3

        mc = grep_source(src, "demo.jl", "my_check"; kind = "macro")
        @test length(mc) == 1
        @test mc[1].line == 6

        cl = grep_source(src, "demo.jl", "println"; kind = "call")
        @test length(cl) == 1
        @test cl[1].line == 10

        imp = grep_source(src, "demo.jl", "StrictCore"; kind = "import")
        @test length(imp) == 1
        @test imp[1].line == 2
    end

    @testset "JSON output escaping" begin
        rep = GrepReport(Int64(1), [GrepMatch("a\"b.jl", Int64(4), "fn", "foo")])
        js = format_json(rep)
        @test occursin("\"files_scanned\":1", js)
        @test occursin("a\\\"b.jl", js)
        @test occursin("\"kind\":\"fn\"", js)
    end
end
