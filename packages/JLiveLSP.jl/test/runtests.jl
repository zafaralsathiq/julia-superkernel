using StrictCore
using Test
using JLiveLSP

@testset "JLiveLSP" begin
    mod = Module(:LiveLspFixture)
    Core.eval(mod, quote
        alpha_val = 42
        alpha_fn(x) = x + 1
        _private_val = 99
        sales = (revenue = [10.0, 20.0], region = ["north", "south"], count = [1, 2])
    end)

    @testset "live Main symbol completions" begin
        all_items = complete_symbols(mod)
        labels = [i.label for i in all_items]
        @test "alpha_val" in labels
        @test "alpha_fn" in labels
        @test "sales" in labels
        @test !("_private_val" in labels)

        pref_items = complete_symbols(mod, "alpha_")
        @test Set([i.label for i in pref_items]) == Set(["alpha_val", "alpha_fn"])

        fn_item = first(filter(i -> i.label == "alpha_fn", pref_items))
        @test fn_item.kind == "function"
        d = to_completion_dict(fn_item)
        @test d["label"] == "alpha_fn"
        @test d["kind"] == 3
    end

    @testset "Tables.jl column and property completions" begin
        tbl = (revenue = [10.0, 20.0], region = ["north", "south"], count = [1, 2])
        res = complete_table_columns(tbl, "re")
        @test is_ok(res)
        items = unwrap(res)
        @test [i.label for i in items] == ["revenue", "region"]
        @test all(i -> i.kind == "column", items)
        @test items[1].detail == "Float64"

        dot_items = complete_symbols(mod, "sales.re")
        @test [i.label for i in dot_items] == ["region", "revenue"]

        @test is_err(complete_table_columns(42))
        @test unwrap_err(complete_table_columns(42)).code == :not_a_table
    end

    @testset "keystroke AST diagnostics" begin
        src = """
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
        @strict_module module M
            eval(:x)
            @strict_struct struct Good
                y::Int64
            end
        end
        """
        diags = check_keystroke(src)
        codes = [d.code for d in diags]
        @test "bare_struct" in codes
        @test "untyped_result" in codes
        @test "silent_catch" in codes
        @test "forbidden_call" in codes
        @test count(==("bare_struct"), codes) == 1

        err_diag = first(filter(d -> d.code == "untyped_result", diags))
        dd = to_diagnostic_dict(err_diag)
        @test dd["severity"] == 1
        @test dd["source"] == "JLiveLSP"
        @test dd["range"]["start"]["line"] == 3

        bad_syntax = check_keystroke("x = 1 + )")
        @test any(d -> d.code == "parse_error", bad_syntax)

        # Relaxed Main allows eval outside @strict_module
        @test isempty(check_keystroke("eval(:x)\nprintln(ENV[\"HOME\"])"; strict_all = false))
    end

    @testset "keystroke diagnostic budget (< 50 ms on 200 lines)" begin
        lines = String["function f_$i(x::Int64)::Int64; return x + $i; end" for i in 1:200]
        buf = join(lines, "\n")
        # Warm up once
        check_keystroke(buf)
        elapsed_ms = (@elapsed diags = check_keystroke(buf)) * 1000
        @info "JLiveLSP 200-line keystroke timing (ms)" elapsed_ms = round(elapsed_ms; digits = 2)
        @test isempty(diags)
        @test elapsed_ms < 50.0
    end
end
