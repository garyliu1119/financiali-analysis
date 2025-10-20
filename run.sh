#!/usr/bin/env bash
set -euo pipefail

# Create venv if not present
if [ ! -d ".venv" ]; then
  python3 -m venv .venv
fi

# Activate and install requirements
# shellcheck source=/dev/null
. .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt

# Run the script with any passed args
python stock_query.py "$@"
