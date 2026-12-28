# Spec: `JTableView.jl` (`positron.dataExplorer`)

## Upstream Sources
- `positron-julia/julia/Positron/src/data_explorer_comm.jl` (target name `positron.dataExplorer`, camelCase)
- `specs/STYLE_BLOOD_JULIA.md` (concrete `@strict_struct`, `Union{Ok{T,E},Err{T,E}}`, zero silent `catch`, Layer 1 isolation)

## Dependencies
- `StrictCore.jl` (local dev)
- `Tables.jl` (minimal leaf library)
- **Never** depends on `JWire.jl`, `JInspect.jl`, or `JPlotSink.jl`.

## Supported `positron.dataExplorer` Operations
- `comm_open` (`open_table_view`) / `get_state` — opens any `Tables.jl` source into a lazy `TableViewState` and returns dataset dimensions, display name, active filters, sort keys, and `supported_features`.
- `get_schema` (`get_schema` / `to_schema_dict`) — returns column names, Positron display types (`boolean`, `integer`, `floating`, `decimal`, `string`, `unknown`), and zero-based `column_index`.
- `search_schema` — filters and sorts schema column indices (`original`, `ascending_name`, `descending_name`, `ascending_type`, `descending_type`).
- `get_data_values` (`get_page` / `get_indices_page`) — lazy slice over `row_indices` view (both contiguous range and arbitrary 0-based `indices`; never copies the full 100k table).
- `get_row_labels` (`to_row_labels_dict`) — returns empty `row_labels`.
- `set_column_filters` — no-op returning `null` (`supported_features` marks it `"unsupported"`).
- `set_sort_columns` (`set_sort!`) — stable multi-column sort on `row_indices` via `sortperm` (`ascending::Bool`).
- `set_row_filters` (`set_filters!`) — filters `row_indices` (`is_null`, `not_null`, `is_empty`, `not_empty`, `is_true`, `is_false`, `set_membership`, `search`, `not_contains`, `starts_with`, `ends_with`, `eq`, `neq`, `gt`, `gte`, `lt`, `lte`, `between`, `not_between`; comm adapter maps `compare` ops to those symbols).
- `export_data_selection` (`export_selection_delimited`) — exports selected rows/columns as `:csv` or `:tsv`.
- `reset_view!` — clears active sort keys and filters and restores `1:total_rows`.

## Hard Exit Gate
- 100,000-row `Tables.jl` table: paging, sorting, and filtering complete under **50 ms**.
