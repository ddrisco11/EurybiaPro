#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PYTHON="${PYTHON:-python3.12}"
ENV_DIR="${EURYBIA_ML_ENV:-$HOME/Library/Application Support/EurybiaPro/ml}"
"$PYTHON" -m venv "$ENV_DIR"
"$ENV_DIR/bin/python3" -m pip install --upgrade pip
"$ENV_DIR/bin/python3" -m pip install -r "$ROOT/backend/requirements.txt"
"$ENV_DIR/bin/python3" -c 'import torch, ultralytics; print("ML environment ready. torch", torch.__version__, "ultralytics", ultralytics.__version__)'
printf '\nSelect this Python in EurybiaPro Settings:\n%s/bin/python3\n' "$ENV_DIR"
