# Macro: `Threads.@spawn`

## Upstream Source
- `docs/raw/pr-13-threadpools/julia_multithreading.md` lines 80-86 and 450 (`## Threadpools`).

## Specification
`Threads.@spawn :interactive f()` schedules `f` on the `:interactive` threadpool; `Threads.@spawn :default f()` schedules compute work on `:default`.
