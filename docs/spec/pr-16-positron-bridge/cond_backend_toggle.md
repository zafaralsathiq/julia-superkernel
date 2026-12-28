# Condition: `"default"` vs `"superkernel"` Toggle

## Upstream Source
- `positron-julia/package.json` (`positron.julia.backend`, `positron.julia.superkernelPath`).

## Specification
`positron.julia.backend` defaults to `"default"`. Only an explicit `"superkernel"` value activates `JuliaSuperKernel.jl`. Missing or unknown values fall back to `"default"` so TidierOrg's kernel stays 100% preserved.
