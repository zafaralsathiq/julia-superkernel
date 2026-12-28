# Macro: `JET.@report_call`

## Upstream Source
- `docs/raw/pr-01-try-macro/jet_tutorial.md` lines 105-150 (`## Analyse methods with @report_call`), from <https://aviatesk.github.io/JET.jl/dev/tutorial/#Analyse-methods-with-@report_call>

## Specification
`@report_call` statically analyzes a call expression for potential type errors (method errors, undefined fields, invalid calls) rather than dynamic dispatch.

## Usage in `StrictCore.jl` Gate
`scripts/check_strictcore_jet.jl` pairs `JET.report_opt` with `JET.report_call` on the same concrete `StrictCore` entrypoints and fails CI on any reported error.
