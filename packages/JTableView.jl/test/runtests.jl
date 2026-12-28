using StrictCore
using Test
using JTableView

@testset "JTableView" begin
    @testset "basic Tables.jl open, schema, page, sort, filter" begin
        tbl = (
            a = [3, 1, 2, 5, 4],
            b = ["c", "a", "b", "e", "d"],
            flag = [true, false, true, false, true],
        )
        res = open_table_view(tbl, "sample")
        @test is_ok(res)
        v = unwrap(res)

        schema = get_schema(v)
        @test length(schema) == 3
        @test schema[1].column_name == "a"
        @test schema[1].type_display == "integer"
        @test schema[2].type_display == "string"
        @test schema[3].type_display == "boolean"

        # Page 0-based rows 1..2 (0-indexed: row_start=1, row_count=2)
        p = get_page(v, 1, 2, Int64[0, 1])
        @test is_ok(p)
        cols = unwrap(p)
        @test cols[1] == ["1", "2"]
        @test cols[2] == ["a", "b"]

        # Sort descending on column 0
        @test is_ok(set_sort!(v, [SortKey(Int64(0), false)]))
        p_sorted = unwrap(get_page(v, 0, 3, Int64[0]))
        @test p_sorted[1] == ["5", "4", "3"]

        # Filter a >= 3 and search b contains "d"
        @test is_ok(set_filters!(v, [RowFilterSpec(Int64(0), :gte, "3", "", false)]))
        @test to_state_dict(v)["table_shape"]["num_rows"] == 3
        @test unwrap(get_page(v, 0, 10, Int64[0]))[1] == ["5", "4", "3"]

        @test is_ok(set_filters!(v, [RowFilterSpec(Int64(1), :search, "D", "", false)]))
        @test to_state_dict(v)["table_shape"]["num_rows"] == 1
        @test unwrap(get_page(v, 0, 5, Int64[1]))[1] == ["d"]

        reset_view!(v)
        @test to_state_dict(v)["table_shape"]["num_rows"] == 5

        # Non-table rejected cleanly
        @test unwrap_err(open_table_view(42)).code == :not_a_table
        @test unwrap_err(get_page(v, 0, 5, Int64[99])).code == :invalid_column

        # Indices lookup, search_schema, row labels, filter result, CSV/TSV export
        idx_res = get_indices_page(v, Int64[4, 0], Int64[0, 1])
        @test is_ok(idx_res)
        @test unwrap(idx_res)[1] == ["4", "3"]
        @test unwrap(idx_res)[2] == ["d", "c"]
        @test unwrap_err(get_indices_page(v, Int64[99], Int64[0])).code == :invalid_row

        @test search_schema(v, "f", "original") == Int64[2]
        @test search_schema(v, "", "ascending_name") == Int64[0, 1, 2]
        @test search_schema(v, "", "descending_name") == Int64[2, 1, 0]

        @test to_schema_dict(v, Int64[1])["columns"][1]["column_name"] == "b"
        @test to_filter_result_dict(Int64(2)) == Dict{String,Any}("selected_num_rows" => Int64(2), "had_errors" => nothing)
        @test to_row_labels_dict(v)["row_labels"] == Vector{Vector{String}}()

        csv_res = export_selection_delimited(v, :csv, 0, 2, Int64[0, 1])
        @test is_ok(csv_res)
        @test unwrap(csv_res)["format"] == "csv"
        @test occursin("a,b\n3,c\n1,a\n", unwrap(csv_res)["data"])

        tsv_res = export_selection_delimited(v, :tsv, 0, 1, Int64[0, 1])
        @test is_ok(tsv_res)
        @test unwrap(tsv_res)["format"] == "tsv"
        @test occursin("a\tb\n3\tc\n", unwrap(tsv_res)["data"])
        @test unwrap_err(export_selection_delimited(v, :xml)).code == :unsupported_format

        # Extended Tidier filter types: set_membership, not_between, starts_with, is_true
        @test is_ok(set_filters!(v, [RowFilterSpec(Int64(1), :set_membership, "", "", false, ["a", "e"], true)]))
        @test to_state_dict(v)["table_shape"]["num_rows"] == 2
        @test is_ok(set_filters!(v, [RowFilterSpec(Int64(0), :not_between, "2", "4", false)]))
        @test unwrap(get_page(v, 0, 10, Int64[0]))[1] == ["1", "5"]
        @test is_ok(set_filters!(v, [RowFilterSpec(Int64(1), :starts_with, "C", "", false)]))
        @test unwrap(get_page(v, 0, 10, Int64[1]))[1] == ["c"]
        @test is_ok(set_filters!(v, [RowFilterSpec(Int64(2), :is_true, "", "", false)]))
        @test to_state_dict(v)["table_shape"]["num_rows"] == 3
    end

    @testset "100k-row hard exit gate (< 50 ms)" begin
        n = 100_000
        big = (
            id = collect(Int64(1):Int64(n)),
            val = [Float64((i * 2654435761) % 10_000) / 100.0 for i in 1:n],
        )
        v = unwrap(open_table_view(big, "big100k"))

        # Warm up once
        unwrap(get_page(v, 0, 50, Int64[0, 1]))
        set_sort!(v, [SortKey(Int64(1), true)])
        set_filters!(v, [RowFilterSpec(Int64(1), :gte, "50.0", "", false)])
        reset_view!(v)

        t_page = (@elapsed unwrap(get_page(v, 50_000, 100, Int64[0, 1]))) * 1000
        t_sort = (@elapsed set_sort!(v, [SortKey(Int64(1), false)])) * 1000
        t_filter = (@elapsed set_filters!(v, [RowFilterSpec(Int64(1), :between, "20.0", "80.0", false)])) * 1000

        @info "JTableView 100k timings (ms)" page_ms = round(t_page; digits = 2) sort_ms = round(t_sort; digits = 2) filter_ms = round(t_filter; digits = 2)
        @test t_page < 50.0
        @test t_sort < 50.0
        @test t_filter < 50.0
    end
end
