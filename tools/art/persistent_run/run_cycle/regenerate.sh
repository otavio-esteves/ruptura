#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ ! -x .venv/bin/python ]; then
    python3 -m venv .venv
    .venv/bin/pip install -r requirements.txt
fi
.venv/bin/python run_cycle/build.py "$@"
.venv/bin/python -m unittest discover -s tests -v

.venv/bin/python run_cycle/diagnose.py
