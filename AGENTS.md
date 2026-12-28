# AGENTS.md — Julia Tooling Workspace (`julia-superkernel`)

## 1. Mission & Design Philosophy

This repository builds Blood-inspired **strict safety primitives (`StrictCore.jl`)** and standalone native Julia CLI tools (**`jcheck`**, **`jgrep`**) designed to complement `TidierOrg/positron-julia` without duplicating what Positron already ships.

- **Zero duplicated work:** `TidierOrg/positron-julia` already provides a working Console, Variables pane, Data Explorer, and Plots. Do **not** rewrite those in this repo.
- **Primary goal — Faster, cleaner Julia DX:** Pair `StrictCore.jl` + sub-second `jcheck` / `jgrep` CLIs with `JETLS.jl` diagnostics in `positron-julia`.
- **Core rule — Strict inside, effortless outside:** Blood-style safety (`Result{T,E}`, explicit capabilities, `@strict_struct`) is strictly opt-in for `@strict_module` packages and `jcheck` runs. It must **never** add friction to interactive exploration in `Main`.
- **Runtime target:** Pure Julia **1.12.2+ / 1.13**, `Pkg.Apps`, and `JuliaC` (`--trim=safe --bundle`) for standalone CLI binaries. Do **not** introduce Rust/`libjulia` or fork the Julia compiler.

---

## 2. Workspace Layout & Dependency Graph

```text
.
├── packages/
│   └── StrictCore.jl/        # Layer 0: Result{T,E}, @strict_struct, capability traits (ZERO deps)
├── apps/
│   ├── jcheck/               # Layer 1: Standalone AST purity/capability & Manifest FFI checker CLI
│   ├── jgrep/                # Layer 1: Standalone Julia AST-aware code search CLI
│   └── trim_smoke/           # CI template verifying `juliac --trim=safe` on a minimal @main
└── scripts/                  # Build, trim, and CI verification scripts
```

### Strict Dependency Rule

1. **Layer 0 (`StrictCore.jl`)** has **zero** external package dependencies.
2. **Layer 1 apps (`jcheck`, `jgrep`)** may depend on `StrictCore.jl` and `JuliaSyntax.jl` only. They must compile cleanly with `juliac --trim=safe`.
3. Do **not** re-introduce `JWire.jl`, `JInspect.jl`, `JTableView.jl`, `JPlotSink.jl`, or a custom Jupyter kernel here — integrate directly with `TidierOrg/positron-julia` instead.

---

## 3. Non-Negotiable Engineering Invariants

### Blood-Style Safety Boundaries

- **Concrete structs only:** All core and CLI domain structs must use `@strict_struct` (zero `Any` or abstract field types). This guarantees both `JET.jl` type stability and `juliac --trim=safe` compatibility.
- **Typed errors (`Result{T, E}`):** Internal logic must return `Result{T, E}` — never throw exceptions for control flow and never write silent `catch` blocks.
- **Explicit capabilities:** Functions inside `@strict_module` must not call hidden `open`, `run`, `eval`, `include`, `ENV`, `now`, `ccall`, or `unsafe_*`. Pass explicit capability structs (`Live*` OS / `Sim*` in-memory) so logic tests offline in milliseconds.

### IDE & Runtime Safety

- **Never restrict `Main`:** `@strict_module` rules are strictly opt-in per module or `Project.toml` flag.
- **Two-tier diagnostics in `positron-julia`:**
  - *Keystroke-fast (optional):* `jcheck` AST rules for `@strict_module` files.
  - *Compiler-accurate:* `JETLS.jl` (replacing or running alongside `LanguageServer.jl`).

---

## 4. Streamlined 3-Phase Roadmap

| Phase | Scope | Hard Exit Gate |
| --- | --- | --- |
| **1. Core & Native CLIs** | `StrictCore.jl`, `jcheck`, `jgrep` (compiled with `juliac --trim=safe`) | Both CLIs run standalone under 100 ms and pass on `StrictCore.jl` |
| **2. Fast Diagnostics in `positron-julia`** | Add `JETLS.jl` support + optional `jcheck` diagnostic provider for `@strict_module` files | Fast diagnostics in Positron without `lsdepot` noise or blocking `Main` |
| **3. Onboarding & Upstream PR** | Cut cold-start / multi-process friction; open focused PRs to `TidierOrg/positron-julia` | Measurably faster startup; clean upstream-ready PRs |

---

## 5. Required Verification Before Completing Any Task

1. **Unit tests:** `julia --project=packages/StrictCore.jl -e 'using Pkg; Pkg.test()'` (and app test suites once added).
2. **Trim smoke test (when touching `StrictCore.jl` or `apps/*`):** Verify `juliac --trim=safe --experimental --bundle` succeeds cleanly.
3. **Static check (once `jcheck` exists):** Run `jcheck` on modified packages/apps.

---

## 6. Agent Operating Rules

- **Read before editing:** Inspect the target package's `Project.toml`, `src/`, and `test/` before proposing or writing code.
- **Smallest working diff:** Prefer deleting or simplifying code over adding layers, wrapper interfaces with one implementation, or speculative config flags.
- **No magic shortcuts:** If a temporary limit is necessary, mark it explicitly with a `# shortcut: <limit and reason>` comment.
- **Concrete failure cases:** Tie every bug report or test to a specific input/event and expected vs. actual result.
