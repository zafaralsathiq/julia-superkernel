# Condition: Crash / Stderr Output Logging

## Upstream Source
- `positron-julia/src/kernel-spec.ts` (`LOGGER.info` / `--logfile`).

## Specification
When `backend === "superkernel"`, `createJuliaKernelSpec` logs the resolved `superkernelPath` and launch `argv` via `LOGGER.info`, and passes `--logfile {log_file}` so Positron's supervisor streams kernel stdout/stderr cleanly into the Output pane on startup or crash.
