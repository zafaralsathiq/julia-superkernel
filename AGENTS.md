```markdown
# AGENTS.md — Julia Super-Kernel Workspace

## 1. Mission & Design Philosophy

This repository builds a modular, Blood-inspired **Julia Super-Kernel** (Jupyter ZeroMQ + Positron Comms + Live LSP + DAP in one shared session) and standalone native CLI tools (`jcheck`, `jgrep`).

- **Primary goal — Zero-friction Julia DX & onboarding:** Make Julia feel as effortless as R and Python in Positron so existing data developers can adopt Julia without fighting setup, slow cold starts, or broken tooling.
- **Target consumer:** `TidierOrg/positron-julia` (opt-in backend), plus standard Jupyter/LSP/DAP clients (VS Code, Neovim, Zed).
- **Core rule — Strict inside, effortless outside:** Blood-style safety (`Result{T,E}`, explicit capabilities, `@strict_struct`) is enforced on *our* kernel bricks and opt-in `@strict_module` user packages so the IDE never freezes or crashes—it must **never** add friction to interactive exploration in `Main`.
- **Modular architecture:** Tiny zero-dependency core + sharp, independent single-purpose packages + thin host glue. Never build a monolith.
- **Blood Style Authority:** All API shapes, error handling, capability boundaries, and CLI outputs must conform to `specs/STYLE_BLOOD_JULIA.md` (grounded in `docs/raw/blood/SKILL.md` and `docs/raw/blood/guide/`).
- **Runtime target:** Pure Julia **1.12.2+ / 1.13** (`--threads=auto,1` with `:interactive` threadpool), `Pkg.Apps`, and `JuliaC` (`--trim=safe --bundle`) for standalone CLI binaries. Do **not** introduce Rust/`libjulia` or fork the Julia compiler.

---

## 2. Workspace Layout & Dependency Graph

```text
.
├── packages/
│   ├── StrictCore.jl/        # Layer 0: Result{T,E}, @strict_struct, capability traits (ZERO deps)
│   ├── JWire.jl/             # Layer 1: Jupyter ZeroMQ + Positron comm framing
│   ├── JInspect.jl/          # Layer 1: Main variable summaries (positron.variables)
│   ├── JTableView.jl/        # Layer 1: Lazy Tables.jl paging/sort/filter (positron.dataExplorer)
│   ├── JPlotSink.jl/         # Layer 1: MIME plot capture (positron.plot)
│   ├── JLiveLSP.jl/          # Layer 1: Live Main/column completions + keystroke AST diagnostics
│   ├── JDap.jl/              # Layer 1: In-session DAP state & breakpoint registry
│   └── JuliaSuperKernel.jl/  # Layer 3: Thin host coordinator glue
├── apps/
│   ├── jcheck/               # Layer 2: Standalone AST purity, layer, & FFI checker CLI
│   ├── jgrep/                # Layer 2: Standalone Julia AST-aware code search CLI
│   └── trim_smoke/           # Layer 2: StrictCore juliac --trim=safe smoke binary
├── fixtures/
│   └── positron/             # Recorded golden JSON frames for positron.variables contract tests
└── scripts/                  # Build, trim, and CI verification scripts

```

### Strict Dependency Rule (CI-Enforced)

1. **Layer 0 (`StrictCore.jl`)** has **zero** external package dependencies.
2. **Layer 1 bricks** (`JWire`, `JInspect`, `JTableView`, `JPlotSink`, `JLiveLSP`, `JDap`) may depend on `StrictCore.jl`, Julia stdlibs (`Base64`, `Dates`, `SHA`, `UUIDs`), and minimal leaf libraries (`Tables.jl`, `JuliaSyntax.jl`, `ZMQ.jl`, `JSON3.jl`, `DebugAdapter.jl`), **never on each other**.
3. **Layer 2 apps** (`jcheck`, `jgrep`, `trim_smoke`) may depend only on `StrictCore.jl` (and `Base.JuliaSyntax` built into Julia 1.12+, or `JuliaSyntax.jl`). They must compile cleanly with `juliac --trim=safe`.
4. **Layer 3 (`JuliaSuperKernel.jl`)** is the **only** package allowed to import multiple Layer 1 bricks.

---

## 3. Non-Negotiable Engineering Invariants

### Blood-Style Safety Boundaries

* **Concrete structs only:** Protocol, DTO, and diagnostic structs use `@strict_struct` (zero `Any` or abstract field types), keeping `StrictCore.jl` and `apps/*` compatible with `JET.jl` and `juliac --trim=safe`. Runtime/callback/bootstrap containers (`StrictCore` definitions, `CommContext`/`CommHandler`/`KernelCallbacks`, `InspectorState`, `PlotSink`, `TableViewState`, `SuperKernelSession`) are plain structs where `Function` callbacks, `Module`, `Vector{AbstractVector}`, or inner constructors are required; `jcheck` warns on bare structs outside `@strict_module` and errors on them inside `@strict_module` / `--strict-all`.
* **Typed errors (`Result{T, E}`):** Internal logic must return `Result{T, E}`—never throw exceptions for control flow and never write silent `catch` blocks.
* **Single exception adapter:** External throwing libraries (`ZMQ.jl`, `JSON3.jl`, `DebugAdapter.jl`) must be wrapped in **one** thin `try/catch` adapter at the outermost transport boundary that converts exceptions into typed `Result` errors.
* **Explicit capabilities:** Functions inside `@strict_module` must not call hidden `open`, `run`, `eval`, `include`, `ENV`, `now`, `ccall`, or `unsafe_*`. Pass explicit capability structs (with `Live` OS and `Sim` in-memory implementations) so every brick tests offline in milliseconds.
### Zero-Friction DX & Positron Parity
- **Positron parity first:** Variables, Data Explorer, Plots, Help, and Console execution must match Positron's R/Python UX conventions (keyboard flows, lazy table scrolling, instant variable previews, clickable help) so migrating data scientists have zero re-learning overhead.
- **Zero-config startup:** Auto-detect the active `Project.toml` / `juliaup` channel and pre-warm common interactive paths. Never require users to hand-edit JSON config files or flags to get a working session.
- **Friendly surface errors:** In `JInspect.jl`, `JTableView.jl`, and `JWire.jl`, translate internal kernel/protocol failures into short, plain-English messages instead of dumping raw Julia stack traces into Positron UI panes.
- **Silent, fast background defaults:** Precompile/cache aggressively, keep keystroke diagnostics under 50 ms, and never block the console prompt while background indexing or `JETLS.jl` runs.
- **Progressive strictness:** A beginner running `CSV.read` and `DataFrames` in the console gets 100% standard, relaxed Julia. Only when a developer opts into `@strict_module` or runs `jcheck` do Blood-style capability and purity gates turn on.

--- 

### IDE & Runtime Safety

* **Never restrict `Main`:** `@strict_module` rules are strictly opt-in per module or `Project.toml` flag. Never enforce capability or purity blocks on the user's interactive Positron Console (`Main`).
* **Two-tier diagnostics only:**
* *On keystroke (under 50 ms):* `JuliaSyntax.jl` + `jcheck` AST rules on the `:interactive` threadpool.
* *On save (debounced background task):* `JETLS.jl` / `JET.jl` compiler diagnostics. **Never** run `JET.jl` on keystroke.


* **Do not rewrite static LSP:** Delegate static type inference and go-to-definition to `JETLS.jl`. `JLiveLSP.jl` only handles live session state (`Main` symbols, macro-generated bindings, loaded `Tables.jl` column names) and keystroke `jcheck` rules.
* **Stateless transport for crash recovery:** Assume user code can segfault or OOM the kernel. Keep LSP/comm transport state reconstructible so `TidierOrg/positron-julia` can restart the process and re-sync open buffers cleanly.

---

## 4. Integration Contract (`TidierOrg/positron-julia`)

`JuliaSuperKernel.jl` must expose and preserve this CLI contract:

```bash
julia --threads=auto,1 --project=/path/to/JuliaSuperKernel.jl -m JuliaSuperKernel \
  --connection-file /path/to/kernel-1234.json \
  --lsp-port 4321 \
  --dap-port 4322 \
  --project /path/to/user/Project.toml

```

---

## 5. Phased Roadmap & Scope Guardrails

Do not build features from later phases until the current phase's exit gate passes.

| Phase | Scope | Hard Exit Gate |
| --- | --- | --- |
| **0. Setup** | Workspace scaffold, recorded `positron.variables` JSON fixtures, `juliac --trim=safe` hello-world | Fixtures captured; trimmed `@main` binary runs |
| **1. Vertical Slice** | `StrictCore.jl`, `JWire.jl`, `JInspect.jl`, thin `JuliaSuperKernel.jl` | Positron Console executes Julia and updates Variables pane |
| **2. Tables & Plots** | `JTableView.jl`, `JPlotSink.jl` | 100k-row `Tables.jl` paging/sort/filter under 50 ms; MIME plots render |
| **3. Native CLIs** | `jcheck`, `jgrep` (skip `jfd`/`jjq` until post-v1.0) | Both run standalone under 100 ms and pass on Phase 1–2 bricks |
| **4. Live LSP & DAP** | `JLiveLSP.jl`, `JDap.jl` | Live completions + keystroke `jcheck` + save-time `JETLS.jl` + live breakpoints |
| **5. Upstream PR** | Crash-recovery tests, cross-platform CI, `positron-julia` opt-in backend PR *(in progress)* | CI green on Linux/Windows; clean opt-in toggle in `positron-julia` |

---

## 6. Required Verification Before Completing Any Task

Every change must pass all applicable checks before you finish:

1. **Brick unit tests:** `julia --project=packages/<Pkg>.jl -e 'using Pkg; Pkg.test()'`
2. **Contract tests (when touching comms/tables/inspect):** Verify golden JSON fixtures in `fixtures/positron/` match exact output schemas. Never silently overwrite a golden fixture without documenting the upstream Positron protocol change.
3. **Static & dependency gate (`jcheck`):** Run `apps/jcheck/build/bin/jcheck packages apps` (optionally `--strict-ffi` for pure-Julia targets) to verify zero brick-to-brick imports, zero `::Result` returns, zero silent catches, and zero forbidden calls inside `@strict_module`.
4. **Trim smoke test (when touching `StrictCore.jl` or `apps/*`):** Verify `juliac --trim=safe` succeeds with zero dynamic-dispatch or `Any` trim errors.

---

## 7. Agent Operating Rules

* **Read before editing:** Inspect the target package's `Project.toml`, `src/`, and `test/` before proposing or writing code.
* **Smallest working diff:** Prefer deleting or simplifying code over adding layers, wrapper interfaces with one implementation, or speculative config flags.
* **No magic shortcuts:** If a temporary limit is necessary, mark it explicitly with a `# shortcut: <limit and reason>` comment.
* **Concrete failure cases:** When reporting bugs or writing tests, always tie every issue or test to a specific input/event and expected vs. actual result.

---

## 8. Docs-First PR Workflow & Blood-Style Coding Rules

Every PR follows a **two-commit docs-first gate** grounded in `docs/raw/blood/` and `specs/STYLE_BLOOD_JULIA.md`:

1. **Commit 1 (`docs/raw/` + `docs/spec/`):** Capture upstream sources with `~/.cargo/bin/firecrawl-local scrape --browser never "<URL>" | jq -r '.data.markdown // .markdown // empty'` (no Docker required) and write one spec file per keyword, function, and condition citing exact line numbers. Reuse existing `docs/raw/` captures when applicable.
2. **Commit 2 (`src/` + `test/`):** Implement only after Commit 1 lands. Never touch `src/` before its `docs/spec/` exists.

### Write this / Not (Julia)

| Write | Not |
| --- | --- |
| `@try expr` (`macro var"try"`, 0-alloc `Ok`/`Err` propagation) | `try ... catch` inside core logic |
| Concrete `Union{Ok{T,E},Err{T,E}}` return type | untyped `::Result` or exceptions for control flow |
| `@strict_struct` + `@check field pred` (returns `Err(ValidationError)`) | untyped `struct`, `::Any`, or `UnionAll` (`Vector`) fields |
| Single outer adapter (`try_wire`, `try_inspect`, `try_plot`, `_try_table`) returning typed `Union{Ok{T,E},Err{T,E}}` | silent `catch` blocks or empty fallbacks |
| `now_ms(cap::ClockCap)` / `wire_recv!(cap::WireCap)` | hidden `time()`, `Dates.now()`, or socket globals |
| `spawn_interactive` (`:interactive`) / `spawn_compute` (`:default`) | running heartbeats or `JInspect` on `:default` |
| `IOBuffer(; maxsize=...)` + `IOContext(:limit=>true, :compact=>true)` | unbounded `sprint(show, val)` on arbitrary objects |
| `e isa Meta.ParseError` (explicit typed catch) | bare `catch` swallowing unexpected bugs |

### Verified Tooling & Naming Conventions

- **Keep `StrictCore.jl` zero-dep:** Run `JET.jl` from a throwaway temp environment (`scripts/check_strictcore_jet.jl`), never add `JET` to `StrictCore.jl/Project.toml`.
- **Trim verification:** Run `bash scripts/check_strictcore_trim.sh` (`juliac --output-exe trim_smoke --trim=safe --experimental --bundle <build_dir> <app_dir>`).
- **Positron naming:** Toggle setting is `positron.julia.backend` (`"default" | "superkernel"`); Data Explorer comm target is `positron.dataExplorer` (camelCase).
- **Live fixtures:** `fixtures/positron/*.json` are recorded verbatim from live Positron sessions — never synthesize fake fixtures.
- **Test command for `JuliaSuperKernel.jl`:** `julia --threads=auto,1 --project=packages/JuliaSuperKernel.jl -e 'using Pkg; Pkg.test(julia_args=`--threads=auto,1`)'`.
