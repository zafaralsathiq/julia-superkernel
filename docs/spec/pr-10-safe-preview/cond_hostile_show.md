# Condition: Hostile `Base.show`

## Upstream Source
- `specs/STYLE_BLOOD_JULIA.md` (no silent swallow; convert external failures into bounded fallback or typed `Err`).

## Contract in `JInspect.jl`
- If a struct's `Base.show` throws `error("boom")`, `_safe_repr` catches it at the single `try_inspect` adapter, returns `"<unprintable $(typeof(val)): boom>"` (truncated to `MAX_DISPLAY_CHARS`), and marks `is_truncated` cleanly in `< 5 ms`.
