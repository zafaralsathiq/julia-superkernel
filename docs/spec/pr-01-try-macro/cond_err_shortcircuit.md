# Condition: `Ok` / `Err` Short-Circuit & Zero-Alloc Unwrap

## Upstream Sources
- `docs/raw/pr-01-try-macro/jet_tutorial.md` lines 16-39 (`## Detecting type instability with @report_opt`), from <https://aviatesk.github.io/JET.jl/dev/tutorial/#Detecting-type-instability-with-@report_opt>
- `docs/raw/pr-01-try-macro/julia_metaprogramming.md` lines 729-744 (`### Hygiene` closure-scope caveat), from <https://docs.julialang.org/en/v1/manual/metaprogramming/#Hygiene>

## Specification
Given `tmp = $(esc(ex))`:
1. If `tmp isa StrictCore.Ok`, evaluate to `tmp.value` directly with zero heap allocation for concrete `Ok{T,E}`.
2. If `tmp isa StrictCore.Err`, immediately execute `return tmp` directly in the caller's enclosing function, preserving the exact `Err` instance with zero allocation and skipping all subsequent statements.
3. If `tmp` is neither `StrictCore.Ok` nor `StrictCore.Err`, throw a `TypeError(:var"@try", Result, tmp)` (via explicit `throw(TypeError(...))`) rather than silently passing an invalid value through.
4. No closure wrapping: unlike `timeit(() -> $(esc(ex)))` (`julia_metaprogramming.md` line 734), `@try` expands inline so variable scopes, `return`, and type inference stay flat and `@report_opt`-clean.

## Verification Criteria
- Concrete `Ok{Int,String}(42)` unwrapped via `@try` allocates **0 bytes** (`@allocated`).
- `Err{Int,String}("boom")` triggers immediate early return before subsequent statements execute.
- Shadowing local variables (`r`, `val`, `Ok`, `Err`, `is_ok`, `res`) in the caller does not break expansion or behavior.
- Passing a non-`Result` raises an error rather than silently returning it.
