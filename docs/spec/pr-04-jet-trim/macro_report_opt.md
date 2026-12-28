# Macro: `JET.@report_opt`

## Upstream Source
- `docs/raw/pr-01-try-macro/jet_tutorial.md` lines 16-39 (`## Detecting type instability with @report_opt`), from <https://aviatesk.github.io/JET.jl/dev/tutorial/#Detecting-type-instability-with-@report_opt>

## Specification
`@report_opt` statically analyzes a call expression across its full call chain and reports runtime/dynamic dispatch and type instabilities.

## Usage in `StrictCore.jl` Gate
`scripts/check_strictcore_jet.jl` runs `JET.report_opt` on the concrete `StrictCore` hot paths (`Ok`, `Err`, `@try`, `SimClock`, `SimWire`, and `@strict_struct` refined construction) and fails with non-zero exit status if any optimization report is emitted.
