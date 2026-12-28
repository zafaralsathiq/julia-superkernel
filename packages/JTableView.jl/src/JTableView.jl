module JTableView

using StrictCore
using Tables

export TableError, ColumnInfo, SortKey, RowFilterSpec, TableViewState
export open_table_view, get_schema, get_page, get_indices_page, search_schema, set_sort!, set_filters!, reset_view!
export to_schema_dict, to_state_dict, to_data_values_dict, to_filter_result_dict, to_row_labels_dict, export_selection_delimited

@strict_struct struct TableError
    code::Symbol
    message::String
end

@strict_struct struct ColumnInfo
    column_index::Int64
    column_name::String
    column_label::String
    type_name::String
    type_display::String
end

@strict_struct struct SortKey
    column_index::Int64
    ascending::Bool
end

@strict_struct struct RowFilterSpec
    column_index::Int64
    filter_type::Symbol
    value::String
    right_value::String
    case_sensitive::Bool
    values::Vector{String}
    inclusive::Bool
end

RowFilterSpec(
    column_index::Int64,
    filter_type::Symbol,
    value::String,
    right_value::String,
    case_sensitive::Bool,
) = RowFilterSpec(column_index, filter_type, value, right_value, case_sensitive, String[], true)

mutable struct TableViewState
    title::String
    col_names::Vector{String}
    columns::Vector{AbstractVector}
    schema::Vector{ColumnInfo}
    total_rows::Int64
    row_indices::Vector{Int64}
    sort_keys::Vector{SortKey}
    filters::Vector{RowFilterSpec}
end

function _map_display_type(T::Type)::String
    U = Base.nonmissingtype(T)
    U <: Bool && return "boolean"
    U <: Integer && return "integer"
    U <: AbstractFloat && return "floating"
    U <: Real && return "decimal"
    U <: AbstractString && return "string"
    U <: Symbol && return "string"
    return "unknown"
end

"""
Single outer exception adapter for third-party `Tables.jl` implementations.
Converts thrown exceptions into typed `Err(TableError)` values (no silent `catch`).
"""
function _try_table(f, ::Type{T}, code::Symbol = :table_access_error)::Union{Ok{T,TableError},Err{T,TableError}} where {T}
    try
        return Ok{T,TableError}(f())
    catch e
        return Err{T,TableError}(TableError(code, sprint(showerror, e)))
    end
end

"""
Open any `Tables.jl`-compatible source as a lazy indexed `TableViewState`.
Returns `Union{Ok{TableViewState,TableError},Err{TableViewState,TableError}}`.
"""
function open_table_view(
    tbl,
    title::AbstractString = "Data",
)::Union{Ok{TableViewState,TableError},Err{TableViewState,TableError}}
    if !Tables.istable(tbl)
        return Err{TableViewState,TableError}(
            TableError(:not_a_table, "Value of type $(typeof(tbl)) does not implement Tables.jl"),
        )
    end
    access = _try_table(Tuple{Vector{String},Vector{AbstractVector}}, :table_access_error) do
        cols_nt = Tables.columns(tbl)
        raw_names = collect(Tables.columnnames(cols_nt))
        col_names = String[String(n) for n in raw_names]
        columns = AbstractVector[Tables.getcolumn(cols_nt, n) for n in raw_names]
        (col_names, columns)
    end
    if is_err(access)
        return Err{TableViewState,TableError}(unwrap_err(access))
    end
    col_names, columns = unwrap(access)
    nrows = isempty(columns) ? Int64(0) : Int64(length(columns[1]))
    schema = ColumnInfo[
        ColumnInfo(
            Int64(i - 1),
            col_names[i],
            col_names[i],
            string(eltype(columns[i])),
            _map_display_type(eltype(columns[i])),
        )
        for i in eachindex(columns)
    ]
    indices = collect(Int64(1):nrows)
    return Ok{TableViewState,TableError}(
        TableViewState(String(title), col_names, columns, schema, nrows, indices, SortKey[], RowFilterSpec[]),
    )
end

get_schema(view::TableViewState)::Vector{ColumnInfo} = view.schema

function _format_cell(val)::Union{String,Nothing}
    (val === missing || val === nothing) && return nothing
    return string(val)
end

"""
Return a lazy 0-based page slice `(col_indices => Vector{Union{String,Nothing}})` over `view.row_indices`.
"""
function get_page(
    view::TableViewState,
    row_start::Integer,
    row_count::Integer,
    col_indices::Vector{Int64} = collect(Int64(0):Int64(length(view.columns) - 1)),
)::Union{Ok{Vector{Vector{Union{String,Nothing}}},TableError},Err{Vector{Vector{Union{String,Nothing}}},TableError}}
    n = length(view.row_indices)
    s = max(1, Int(row_start) + 1)
    e = min(n, s + max(0, Int(row_count)) - 1)
    cols_out = Vector{Vector{Union{String,Nothing}}}(undef, length(col_indices))
    for (out_i, cidx0) in enumerate(col_indices)
        cidx = Int(cidx0) + 1
        if cidx < 1 || cidx > length(view.columns)
            return Err{Vector{Vector{Union{String,Nothing}}},TableError}(
                TableError(:invalid_column, "Column index $cidx0 out of bounds"),
            )
        end
        col = view.columns[cidx]
        if s > e
            cols_out[out_i] = Union{String,Nothing}[]
        else
            page = Vector{Union{String,Nothing}}(undef, e - s + 1)
            @inbounds for k in s:e
                page[k - s + 1] = _format_cell(col[view.row_indices[k]])
            end
            cols_out[out_i] = page
        end
    end
    return Ok{Vector{Vector{Union{String,Nothing}}},TableError}(cols_out)
end

"""
Return arbitrary 0-based row indices `(DataSelectionIndices)` over `view.row_indices`.
"""
function get_indices_page(
    view::TableViewState,
    row_indices_0based::Vector{Int64},
    col_indices::Vector{Int64} = collect(Int64(0):Int64(length(view.columns) - 1)),
)::Union{Ok{Vector{Vector{Union{String,Nothing}}},TableError},Err{Vector{Vector{Union{String,Nothing}}},TableError}}
    n = length(view.row_indices)
    cols_out = Vector{Vector{Union{String,Nothing}}}(undef, length(col_indices))
    for (out_i, cidx0) in enumerate(col_indices)
        cidx = Int(cidx0) + 1
        if cidx < 1 || cidx > length(view.columns)
            return Err{Vector{Vector{Union{String,Nothing}}},TableError}(
                TableError(:invalid_column, "Column index $cidx0 out of bounds"),
            )
        end
        col = view.columns[cidx]
        page = Vector{Union{String,Nothing}}()
        sizehint!(page, length(row_indices_0based))
        @inbounds for r0 in row_indices_0based
            r1 = Int(r0) + 1
            if 1 <= r1 <= n
                push!(page, _format_cell(col[view.row_indices[r1]]))
            else
                return Err{Vector{Vector{Union{String,Nothing}}},TableError}(
                    TableError(:invalid_row, "Row index $r0 out of bounds"),
                )
            end
        end
        cols_out[out_i] = page
    end
    return Ok{Vector{Vector{Union{String,Nothing}}},TableError}(cols_out)
end

function search_schema(
    view::TableViewState,
    term::AbstractString = "",
    sort_order::AbstractString = "original";
    case_sensitive::Bool = false,
)::Vector{Int64}
    needle = case_sensitive ? String(term) : lowercase(String(term))
    matches = Int64[]
    for c in view.schema
        if isempty(needle)
            push!(matches, c.column_index)
        else
            hay = case_sensitive ? c.column_name : lowercase(c.column_name)
            occursin(needle, hay) && push!(matches, c.column_index)
        end
    end
    if sort_order == "ascending_name"
        sort!(matches; by = i -> lowercase(view.schema[Int(i) + 1].column_name))
    elseif sort_order == "descending_name"
        sort!(matches; by = i -> lowercase(view.schema[Int(i) + 1].column_name), rev = true)
    elseif sort_order == "ascending_type"
        sort!(matches; by = i -> view.schema[Int(i) + 1].type_display)
    elseif sort_order == "descending_type"
        sort!(matches; by = i -> view.schema[Int(i) + 1].type_display, rev = true)
    end
    return matches
end

function _apply_sort_single!(indices::Vector{Int64}, col::AbstractVector, ascending::Bool)
    perm = sortperm(view(col, indices); rev = !ascending, alg = Base.Sort.DEFAULT_UNSTABLE)
    indices .= indices[perm]
    return indices
end

function _matches_filter(col::AbstractVector, idx::Int64, spec::RowFilterSpec)::Bool
    val = @inbounds col[idx]
    ft = spec.filter_type
    is_nil = (val === missing || val === nothing)
    ft === :is_null && return is_nil
    ft === :not_null && return !is_nil
    if ft === :is_empty
        return is_nil || isempty(string(val))
    elseif ft === :not_empty
        return !is_nil && !isempty(string(val))
    elseif ft === :is_true
        return !is_nil && val isa Bool && val === true
    elseif ft === :is_false
        return !is_nil && val isa Bool && val === false
    end
    is_nil && return false

    if ft === :set_membership
        found = string(val) in spec.values
        return spec.inclusive ? found : !found
    elseif ft === :search || ft === :not_contains || ft === :starts_with || ft === :ends_with
        s = spec.case_sensitive ? string(val) : lowercase(string(val))
        needle = spec.case_sensitive ? spec.value : lowercase(spec.value)
        ft === :search && return occursin(needle, s)
        ft === :not_contains && return !occursin(needle, s)
        ft === :starts_with && return startswith(s, needle)
        return endswith(s, needle)
    elseif val isa Real
        target = tryparse(Float64, spec.value)
        target === nothing && return false
        v = Float64(val)
        if ft === :eq
            return v == target
        elseif ft === :neq
            return v != target
        elseif ft === :gt
            return v > target
        elseif ft === :gte
            return v >= target
        elseif ft === :lt
            return v < target
        elseif ft === :lte
            return v <= target
        elseif ft === :between
            hi = tryparse(Float64, spec.right_value)
            hi === nothing && return false
            return target <= v <= hi
        elseif ft === :not_between
            hi = tryparse(Float64, spec.right_value)
            hi === nothing && return false
            return v < target || v > hi
        end
    else
        s = string(val)
        ft === :eq && return s == spec.value
        ft === :neq && return s != spec.value
    end
    return true
end

function _rebuild_indices!(view::TableViewState)
    idx = collect(Int64(1):view.total_rows)
    for spec in view.filters
        cidx = Int(spec.column_index) + 1
        col = view.columns[cidx]
        filtered = Int64[]
        sizehint!(filtered, length(idx))
        @inbounds for r in idx
            if _matches_filter(col, r, spec)
                push!(filtered, r)
            end
        end
        idx = filtered
    end
    # Stable multi-column sort from least-significant to most-significant key
    for k in length(view.sort_keys):-1:1
        sk = view.sort_keys[k]
        col = view.columns[Int(sk.column_index) + 1]
        _apply_sort_single!(idx, col, sk.ascending)
    end
    view.row_indices = idx
    return view
end

function set_sort!(
    view::TableViewState,
    sort_keys::Vector{SortKey},
)::Union{Ok{Int64,TableError},Err{Int64,TableError}}
    for sk in sort_keys
        cidx = Int(sk.column_index) + 1
        if cidx < 1 || cidx > length(view.columns)
            return Err{Int64,TableError}(
                TableError(:invalid_column, "Sort column index $(sk.column_index) out of bounds"),
            )
        end
    end
    view.sort_keys = copy(sort_keys)
    _rebuild_indices!(view)
    return Ok{Int64,TableError}(Int64(length(view.row_indices)))
end

function set_filters!(
    view::TableViewState,
    filters::Vector{RowFilterSpec},
)::Union{Ok{Int64,TableError},Err{Int64,TableError}}
    for spec in filters
        cidx = Int(spec.column_index) + 1
        if cidx < 1 || cidx > length(view.columns)
            return Err{Int64,TableError}(
                TableError(:invalid_column, "Filter column index $(spec.column_index) out of bounds"),
            )
        end
    end
    view.filters = copy(filters)
    _rebuild_indices!(view)
    return Ok{Int64,TableError}(Int64(length(view.row_indices)))
end

function reset_view!(view::TableViewState)
    empty!(view.sort_keys)
    empty!(view.filters)
    view.row_indices = collect(Int64(1):view.total_rows)
    return view
end

function to_schema_dict(
    view::TableViewState,
    col_indices::Vector{Int64} = Int64[],
)::Dict{String,Any}
    selected = isempty(col_indices) ?
        view.schema :
        ColumnInfo[
            view.schema[Int(idx) + 1]
            for idx in col_indices
            if 0 <= idx < length(view.schema)
        ]
    return Dict{String,Any}(
        "columns" => [
            Dict{String,Any}(
                "column_index" => c.column_index,
                "column_name" => c.column_name,
                "column_label" => c.column_label,
                "type_name" => c.type_name,
                "type_display" => c.type_display,
            )
            for c in selected
        ],
    )
end

function to_filter_result_dict(selected_num_rows::Int64)::Dict{String,Any}
    return Dict{String,Any}(
        "selected_num_rows" => selected_num_rows,
        "had_errors" => nothing,
    )
end

function to_row_labels_dict(
    view::TableViewState,
    row_start::Integer = 0,
    row_count::Integer = 0,
)::Dict{String,Any}
    _ = (view, row_start, row_count)
    return Dict{String,Any}("row_labels" => Vector{Vector{String}}())
end

function _escape_delimited_cell(cell::Union{String,Nothing}, delim::Char)::String
    cell === nothing && return ""
    if occursin(delim, cell) || occursin('"', cell) || occursin('\n', cell) || occursin('\r', cell)
        return "\"" * replace(cell, "\"" => "\"\"") * "\""
    end
    return cell
end

function export_selection_delimited(
    view::TableViewState,
    format::Symbol,
    row_start::Integer = 0,
    row_count::Integer = length(view.row_indices),
    col_indices::Vector{Int64} = collect(Int64(0):Int64(length(view.columns) - 1)),
)::Union{Ok{Dict{String,Any},TableError},Err{Dict{String,Any},TableError}}
    if format !== :csv && format !== :tsv
        return Err{Dict{String,Any},TableError}(
            TableError(:unsupported_format, "Unsupported export format: $format"),
        )
    end
    delim = format === :csv ? ',' : '\t'
    page_res = get_page(view, row_start, row_count, col_indices)
    if is_err(page_res)
        return Err{Dict{String,Any},TableError}(unwrap_err(page_res)::TableError)
    end
    cols = unwrap(page_res)::Vector{Vector{Union{String,Nothing}}}
    io = IOBuffer()
    headers = String[
        _escape_delimited_cell(view.col_names[Int(c) + 1], delim)
        for c in col_indices
    ]
    println(io, join(headers, delim))
    nrows = isempty(cols) ? 0 : length(cols[1])
    for r in 1:nrows
        row = String[_escape_delimited_cell(cols[c][r], delim) for c in eachindex(cols)]
        println(io, join(row, delim))
    end
    return Ok{Dict{String,Any},TableError}(Dict{String,Any}(
        "data" => String(take!(io)),
        "format" => String(format),
    ))
end

function to_state_dict(view::TableViewState)::Dict{String,Any}
    return Dict{String,Any}(
        "display_name" => view.title,
        "table_shape" => Dict{String,Any}(
            "num_rows" => Int64(length(view.row_indices)),
            "num_columns" => Int64(length(view.columns)),
        ),
        "table_unfiltered_shape" => Dict{String,Any}(
            "num_rows" => view.total_rows,
            "num_columns" => Int64(length(view.columns)),
        ),
        "has_row_labels" => false,
        "column_filters" => Any[],
        "row_filters" => [
            Dict{String,Any}(
                "column_index" => f.column_index,
                "filter_type" => String(f.filter_type),
                "value" => f.value,
                "right_value" => f.right_value,
                "case_sensitive" => f.case_sensitive,
            )
            for f in view.filters
        ],
        "sort_keys" => [
            Dict{String,Any}("column_index" => sk.column_index, "ascending" => sk.ascending)
            for sk in view.sort_keys
        ],
        "supported_features" => Dict{String,Any}(
            "search_schema" => Dict{String,Any}("support_status" => "supported"),
            "set_column_filters" => Dict{String,Any}("support_status" => "unsupported"),
            "set_row_filters" => Dict{String,Any}("support_status" => "supported"),
            "set_sort_columns" => Dict{String,Any}("support_status" => "supported"),
            "export_data_selection" => Dict{String,Any}(
                "support_status" => "supported",
                "supported_formats" => ["csv", "tsv"],
            ),
        ),
        "connected" => nothing,
        "error_message" => nothing,
    )
end

function to_data_values_dict(
    view::TableViewState,
    row_start::Integer,
    row_count::Integer,
    col_indices::Vector{Int64} = collect(Int64(0):Int64(length(view.columns) - 1)),
)::Union{Ok{Dict{String,Any},TableError},Err{Dict{String,Any},TableError}}
    res = get_page(view, row_start, row_count, col_indices)
    if is_err(res)
        return Err{Dict{String,Any},TableError}(unwrap_err(res)::TableError)
    end
    return Ok{Dict{String,Any},TableError}(Dict{String,Any}("columns" => unwrap(res)))
end

end # module JTableView
