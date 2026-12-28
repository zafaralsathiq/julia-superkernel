# Condition: Table Detection (`is_table` / `kind == "table"`)

## Upstream Source
- `fixtures/positron/variables.update.dataframe.json` (live capture from Positron).

## Contract in `JInspect.jl`
A value is classified as a table without adding a hard `Tables.jl` dependency to `JInspect.jl` when:
- Its type name contains `"DataFrame"`, OR
- It exposes `propertynames` and has a 2D `size` tuple `(nrows, ncols)` alongside a `names` method or `DataFrame`-like interface.

For detected tables:
- `kind = "table"`
- `has_viewer = true`
- `has_children = true`
- `length = Int64(nrows)`
- `display_type = "$(base_type) [$(nrows) x $(ncols)]"`
- `display_value = "[$(nrows) rows x $(ncols) columns] $(base_type)"`
