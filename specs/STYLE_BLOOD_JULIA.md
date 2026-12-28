# Blood-to-Julia Style Contract

Authoritative mapping from Anomaly's **Blood** (`anomalyco/blood`, snapshot `5ce8e6972c17a5113bc293486fed8177785ccb75` in `docs/raw/blood/SOURCE.txt`) to idiomatic, trim-safe Julia in this repository.

## Upstream Sources
- `docs/raw/blood/SOURCE.txt` (`anomalyco/blood` commit `5ce8e6972c17a5113bc293486fed8177785ccb75`)
- `docs/raw/blood/SKILL.md` ("Write this / Not" table and everyday `std` signatures)
- `docs/raw/blood/guide/effects.md` (`needs`/`provide`, `fails`, `?`, `SilentCatch`/`EmptyCatchSwallow`, `defer`/`errdefer`)
- `docs/raw/blood/blood-lang-org.md` (captured from <https://blood-lang.org/>)

## Translation Table

| Blood Pattern (`docs/raw/blood/`) | Julia Equivalent in This Repo | Enforced By |
| --- | --- | --- |
| `needs { std.sys.Fs }` / `provide { MemFs, Clock.Fixed }` (`guide/effects.md` L11–L24) | Explicit capability structs (`ClockCap`, `WireCap`, `FS`, `Env`) with `Live*` and `Sim*` concrete implementations passed in signatures | `StrictCore.jl` + `jcheck` |
| `fails { E }` + `?` propagation (`guide/effects.md` L26–L49) | Concrete `Union{Ok{T,E},Err{T,E}}` + `@try` macro; single outer `try/catch` at FFI/ZMQ edge | `StrictCore.jl` + PR tests |
| `SilentCatch` / `EmptyCatchSwallow` (`guide/effects.md` L47) | Never write silent `catch` blocks or drop errors with `()`; convert exceptions to typed `Err` at the single outer adapter | `jcheck` + PR #6–#11 |
| Refinement types (`type Month = u8 where ...`) | `@strict_struct` (zero `Any`/abstract/`UnionAll` fields) + `@check <field> <pred>` returning `Ok{T,ValidationError}` / `Err{T,ValidationError}` | `StrictCore.jl` + `JET.jl` |
| `blood --json check` & `blood lint --json` | `jcheck --format=json` (sub-second `Base.JuliaSyntax` AST + `Manifest.toml` FFI gate) | `apps/jcheck` |
| `skills/blood/SKILL.md` ("Write this / Not" table) | Short "Write this / Not" table in `AGENTS.md` | `AGENTS.md` |
| `Tasks.Deterministic` / `scope` / `race` | Structured task wrappers + `:interactive` vs `:default` threadpool isolation | `JuliaSuperKernel.jl` |
| *Do not port:* Zero-GC lexical borrow checker (`view`, `move`) | Do not fight Julia's GC; enforce immutability, concrete types, and zero allocations on hot paths | `JET.@report_opt` |

## Write this / Not (Julia)

| Write | Not |
| --- | --- |
| `@try expr` (0-alloc `Ok`/`Err` propagation) | `try ... catch` inside core logic |
| `Union{Ok{T,E},Err{T,E}}` return type | untyped `::Result` or thrown control flow |
| `@strict_struct` + `@check field pred` | untyped `struct`, `::Any`, or `Vector` field |
| `now_ms(cap::ClockCap)` / `wire_recv!(cap::WireCap)` | hidden `time()`, `Dates.now()`, or socket globals |
| `Err(ValidationError(:field, msg))` | silent fallback or `error("boom")` on invalid input |
| `Core.throw(TypeError(...))` only for contract violations | `catch _ -> nothing` |
