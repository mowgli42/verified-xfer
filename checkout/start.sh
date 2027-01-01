#!/usr/bin/env bash
# Start the local operator web UI on the assigned checkout port block.
set -euo pipefail
: "${CHECKOUT_ARTIFACTS:?}"
: "${PORT:?}"
: "${LOOP_ROOT:?}"

# shellcheck source=/dev/null
source "${LOOP_ROOT}/scripts/checkout/_lib.sh"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# ponytail: pip once in start → deps.sh owns install on the laptop pipeline
python3 -m pip install -q -e ".[dev,web]" >/dev/null 2>&1 \
  || python3 -m pip install -e ".[dev,web]" >/dev/null

: >"${CHECKOUT_ARTIFACTS}/pids.txt"

python3 -m uvicorn verified_xfer.web.app:app \
  --host 127.0.0.1 \
  --port "$PORT" \
  >>"${CHECKOUT_ARTIFACTS}/web.log" 2>&1 &
echo "$!" >>"${CHECKOUT_ARTIFACTS}/pids.txt"

wait_for_port "$PORT" 30