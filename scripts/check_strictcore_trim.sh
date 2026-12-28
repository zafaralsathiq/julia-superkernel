#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="${ROOT_DIR}/apps/trim_smoke"
BUILD_DIR="${APP_DIR}/build"
JULIAC_BIN="${JULIAC_BIN:-$(command -v juliac || echo "${HOME}/.julia/bin/juliac")}"

rm -rf "${BUILD_DIR}"
"${JULIAC_BIN}" --output-exe trim_smoke --trim=safe --experimental --bundle "${BUILD_DIR}" "${APP_DIR}"
"${BUILD_DIR}/bin/trim_smoke"
