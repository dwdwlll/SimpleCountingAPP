#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_NAME="${CONDA_ENV_NAME:-simplecounting-backend}"

if ! command -v conda >/dev/null 2>&1; then
    echo "Error: conda command not found." >&2
    echo "Install Miniconda or Anaconda, then retry." >&2
    exit 1
fi

if ! conda env list | awk '{print $1}' | grep -qx "${ENV_NAME}"; then
    echo "Error: conda environment '${ENV_NAME}' not found." >&2
    echo "Run: conda env create -f environment.yml" >&2
    exit 1
fi

cd "${ROOT_DIR}"
exec conda run --no-capture-output -n "${ENV_NAME}" python app.py
