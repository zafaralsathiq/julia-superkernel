# Function: `Base.isconcretetype`

## Upstream Source
- `docs/raw/pr-01-try-macro/julia_base_essentials.md` line 3173 (`isabstracttype` note) and line 3525 (`Base.isconcretetype — Function`), from <https://docs.julialang.org/en/v1/base/base/#Base.isconcretetype>

## Specification
`isconcretetype(T)` returns `true` when `T` is a concrete type that can be instantiated directly, distinguishing concrete types from abstract types and `UnionAll` types such as `Vector` (line 3173).

## Usage in `@strict_struct`
During macro expansion, `@strict_struct` checks resolved field types in `__module__` with `val === Any || isabstracttype(val) || !isconcretetype(val)`, rejecting `Any`, abstract types, and unparameterized `UnionAll` types such as `Vector` at macro-expansion time.
