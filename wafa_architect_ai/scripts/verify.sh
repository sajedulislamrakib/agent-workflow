#!/usr/bin/env bash
# Wafa Architect AI — one-gate verification.
#
# Runs: flutter analyze (0 issues), flutter test (all pass), backend
# typecheck + production build, then (when the engine is live) the gated
# live-contract tests. Exits non-zero on the first failing gate.
set -euo pipefail

FLUTTER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKEND_DIR="${WAFA_BACKEND_DIR:-$HOME/Developer/Company/wafa-architect-ai}"

echo "==> flutter analyze"
(cd "$FLUTTER_DIR" && flutter analyze)

echo "==> flutter test"
(cd "$FLUTTER_DIR" && flutter test)

if [[ -d "$BACKEND_DIR" ]]; then
  echo "==> backend typecheck ($BACKEND_DIR)"
  (cd "$BACKEND_DIR" && npm run typecheck)

  echo "==> backend production build"
  (cd "$BACKEND_DIR" && npm run build)
else
  echo "!! backend repo not found at $BACKEND_DIR — skipping backend gates"
fi

# Live contract tests only make sense against a running engine.
if curl -s -m 3 http://localhost:3333/api/health >/dev/null 2>&1; then
  echo "==> live contract tests (WAFA_E2E=1)"
  (cd "$FLUTTER_DIR" && WAFA_E2E=1 flutter test test/live_contract_test.dart)
else
  echo "!! engine offline on :3333 — skipping live contract tests"
fi

echo "==> ALL GATES PASSED"
