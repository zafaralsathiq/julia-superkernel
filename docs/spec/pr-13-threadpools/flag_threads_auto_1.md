# Flag: `--threads=auto,1`

## Upstream Source
- `docs/raw/pr-13-threadpools/julia_multithreading.md` lines 5-20 and 78-121 (`## Threadpools`), from <https://docs.julialang.org/en/v1/manual/multi-threading/#man-threadpools>

## Specification
`--threads=auto,1` starts Julia with automatic `:default` compute threads and at least 1 dedicated `:interactive` thread so control/inspection tasks are never starved by heavy compute.
