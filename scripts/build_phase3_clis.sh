#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
JULIAC_BIN="${JULIAC_BIN:-$(command -v juliac || echo "${HOME}/.julia/bin/juliac")}"

for app in jcheck jgrep; do
    APP_DIR="${ROOT_DIR}/apps/${app}"
    BUILD_DIR="${APP_DIR}/build"
    rm -rf "${BUILD_DIR}"
    echo "==> Building ${app} with juliac --trim=safe --experimental --bundle"
    "${JULIAC_BIN}" --output-exe "${app}" --trim=safe --experimental --bundle "${BUILD_DIR}" "${APP_DIR}"
done

echo "==> Running standalone jcheck on packages/ (must exit 0)"
"${ROOT_DIR}/apps/jcheck/build/bin/jcheck" --format=json "${ROOT_DIR}/packages"

echo "==> Running standalone jgrep on packages/ (must exit 0)"
"${ROOT_DIR}/apps/jgrep/build/bin/jgrep" --kind=fn open_table_view "${ROOT_DIR}/packages"
