# Spec: `JTableView.jl` (`positron.dataExplorer`)

## Upstream Sources
- `positron-julia/julia/Positron/src/data_explorer_comm.jl` (target name `positron.dataExplorer`, camelCase)
- `specs/STYLE_BLOOD_JULIA.md` (concrete `@strict_struct`, `Union{Ok{T,E},Err{T,E}}`, zero silent `catch`, Layer 1 isolation)

## Dependencies
- `StrictCore.jl` (local dev)
- `Tables.jl` (minimal leaf library)
- **Never** depends on `JWire.jl`, `JInspect.jl`, or `JPlotSink.jl`.

## Supported `positron.dataExplorer` Operations
- `open_dataset` / `get_state` — returns dataset dimensions, display name, active filters, sort keys
- `get_schema` — returns column names, Positron display types (`integer`, `floating`, `boolean`, `string`, `date`, `datetime`, `unknown`), and zero-based `column_index`
- `get_data_values` — lazy slice using `row_indices` view (never copies the full 100k table!)
- `set_sort_columns` — sorts `row_indices` via `sortperm` over requested columns (`ascending::Bool`)
- `set_row_filters` — filters `row_indices` (`is_null`, `not_null`, `compare`, `between`, `search`, `set_membership`)

## Hard Exit Gate
- 100,000-row `Tables.jl` table: paging, sorting, and filtering complete under **50 ms**.
