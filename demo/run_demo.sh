#!/usr/bin/env bash
# One command to reset and run the whole demo.  Extra flags are passed through, e.g.
#   ./run_demo.sh --start-in 5 --manual-start --auto-freeze-me 90
cd "$(dirname "$0")"
[ -d .venv ] || { python3 -m venv .venv && .venv/bin/pip install -q firebase-admin requests; }
exec .venv/bin/python demo.py "$@"
