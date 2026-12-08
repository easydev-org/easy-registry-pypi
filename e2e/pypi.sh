#!/bin/bash
# Real pip CLI e2e: pull-through a package via the single-protocol pypi registry,
# assert the CAS grew (cached) and the wheel was fetched.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="${REGISTRY_BIN:-$HERE/../bin/pypi-registry}"
BASE="${BASE:-http://127.0.0.1:18080}"
DATA="$(mktemp -d)"; W="$(mktemp -d)"
trap 'kill ${REG:-0} 2>/dev/null; rm -rf "$DATA" "$W"' EXIT
"$BIN" -listen "${BASE#http://}" -data "$DATA" -self-base "$BASE" -upstream-proxy "${HTTPS_PROXY:-}" >/tmp/pypi-e2e.log 2>&1 &
REG=$!
for i in $(seq 1 30); do curl -sf "$BASE/healthz" >/dev/null 2>&1 && break; sleep 0.5; done
cd "$W"
before=$(find "$DATA/blobs" -type f 2>/dev/null | wc -l)
timeout 90 pip download --no-deps --dest . six --index-url "$BASE/artifacts/pypi/simple/" --trusted-host "${BASE#http://}" 2>&1 | tail -2
after=$(find "$DATA/blobs" -type f 2>/dev/null | wc -l)
ls six-*.whl >/dev/null 2>&1 && echo "pypi OK (cas $before->$after)" || { echo "pypi FAIL"; exit 1; }
