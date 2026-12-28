# Condition: Heartbeat & `JInspect` Under Load

## Upstream Source
- `docs/raw/pr-13-threadpools/julia_multithreading.md` lines 78-107.

## Contract in `JuliaSuperKernel.jl`
- While a `:default` task is busy computing, an `:interactive` task running `JInspect.collect_variables` and a ping/heartbeat check completes immediately without waiting for the compute task to finish.
