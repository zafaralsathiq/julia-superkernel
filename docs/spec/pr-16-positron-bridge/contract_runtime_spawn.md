# Contract: Positron Runtime Spawn

## Upstream Source
- `positron-julia/src/kernel-spec.ts` (`createJuliaKernelSpec`).

## Specification
`positron-julia` builds a `JupyterKernelSpec` with `{connection_file}` and `{log_file}` placeholders substituted by Positron's supervisor.
- When `positron.julia.backend === "default"` (default), `argv` spawns TidierOrg's original `-i --color=yes -e <startup> {connection_file} --logfile {log_file}` untouched.
- When `positron.julia.backend === "superkernel"`, `argv` spawns `--threads=auto,1 --color=yes --project=<superkernelPath> -m JuliaSuperKernel --connection-file {connection_file} --logfile {log_file}` (plus `--project <userProjectPath>` if set).
