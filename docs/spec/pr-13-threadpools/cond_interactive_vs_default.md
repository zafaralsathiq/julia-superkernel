# Pool Isolation: `:interactive` vs `:default`

## Upstream Source
- `docs/raw/pr-13-threadpools/julia_multithreading.md` lines 78-121 (`## Threadpools`).

## Contract in `JuliaSuperKernel.jl`
- `spawn_interactive(f)` runs low-latency work (variable inspection, heartbeat checks) on `:interactive` when `Threads.threadpoolsize(:interactive) > 0`, falling back gracefully to `:default` otherwise.
- `spawn_compute(f)` runs heavy execution on `:default`.
- `threadpool_status()` reports `(default_threads, interactive_threads, has_interactive)`.
