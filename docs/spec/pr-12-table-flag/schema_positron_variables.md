# Schema: `positron.variables` Payload Fields

## Upstream Source
Recorded verbatim from live `positron-julia` (`kernel.log` at `2026-12-28 13:35:38` and `13:36:19`) into:
- `fixtures/positron/variables.refresh.empty.json`
- `fixtures/positron/variables.update.scalar.json`
- `fixtures/positron/variables.update.dataframe.json`

## Exact Observed Differences Fixed
- Scalar values (e.g. `x = 42`) report `"length": 1` (not `0`).
- Tables (e.g. `5x2 DataFrame`) report:
  - `"display_value": "[5 rows x 2 columns] DataFrame"`
  - `"display_type": "DataFrame [5 x 2]"`
  - `"type_info": "DataFrame"`
  - `"kind": "table"`
  - `"length": 5` (row count)
  - `"has_children": true`
  - `"has_viewer": true`
