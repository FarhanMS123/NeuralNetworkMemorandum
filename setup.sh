#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

build_env=${LITE_BUILD_ENV:-"$PWD/.conda"}
venv=${LITE_VENV:-"$PWD/.venv"}

if [[ -f "$build_env/conda-meta/history" ]]; then
    conda env update --prefix "$build_env" --file build-environment.yml --prune
else
    conda env create --prefix "$build_env" --file build-environment.yml
fi

conda run --no-capture-output --prefix "$build_env" python -m venv "$venv"
conda run --no-capture-output --prefix "$build_env" \
    "$venv/bin/python" -m pip install --no-cache-dir -r requirements.txt
