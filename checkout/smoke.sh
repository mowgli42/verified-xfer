#!/usr/bin/env bash
# Fast functional checks: web UI, local stage dry-run, full pytest (mocked SFTP).
set -euo pipefail
: "${PORT:?}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

health="$(curl -fsS "http://127.0.0.1:${PORT}/api/health")"
case "$health" in
  *'"status":"ok"'* | *'"status": "ok"'*) ;;
  *)
    echo "unexpected /api/health: $health" >&2
    exit 1
    ;;
esac

curl -fsS "http://127.0.0.1:${PORT}/" | grep -q 'verified-xfer'

DEMO="$(mktemp -d)"
trap 'rm -rf "$DEMO"' EXIT
mkdir -p "$DEMO/source" "$DEMO/staging" "$DEMO/results" "$DEMO/retrieved"
echo "checkout smoke payload" >"$DEMO/source/payload.txt"
cat >"$DEMO/config.yaml" <<CFG
backend: local
source_dir: $DEMO/source
staging_dir: $DEMO/staging
results_dir: $DEMO/results
retrieve_to: $DEMO/retrieved
CFG

python3 -m verified_xfer stage -c "$DEMO/config.yaml" --dry-run >/dev/null
python3 -m verified_xfer stage -c "$DEMO/config.yaml" >/dev/null

python3 -m pytest tests/ -q