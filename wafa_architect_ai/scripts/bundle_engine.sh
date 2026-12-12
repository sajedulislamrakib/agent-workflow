#!/usr/bin/env bash
# Stages the production backend (compiled dist + Node runtime + modules)
# into <app>/Contents/Resources/engine so the packaged app can auto-spawn
# its engine with zero terminal steps (see ProcessEngineSupervisor).
#
# Usage: scripts/bundle_engine.sh <path-to-.app> [backend-dir]
# Env:   WAFA_NODE_BIN overrides the Node binary that gets bundled.
set -euo pipefail

APP="${1:?usage: bundle_engine.sh <path-to-.app> [backend-dir]}"
BACKEND="${2:-${WAFA_BACKEND_DIR:-$HOME/Developer/Company/wafa-architect-ai}}"
NODE_BIN="${WAFA_NODE_BIN:-$(command -v node || true)}"
DEST="$APP/Contents/Resources/engine"

[ -d "$APP" ] || { echo "app not found: $APP" >&2; exit 1; }
[ -n "$NODE_BIN" ] && [ -x "$NODE_BIN" ] || { echo "node binary not found (set WAFA_NODE_BIN)" >&2; exit 1; }

echo "== building backend ($BACKEND) =="
(cd "$BACKEND" && npm run build)
[ -f "$BACKEND/dist/server.js" ] || { echo "dist/server.js missing after build" >&2; exit 1; }

echo "== staging engine into $DEST =="
rm -rf "$DEST"
mkdir -p "$DEST"
cp -R "$BACKEND/dist" "$DEST/dist"
cp "$BACKEND/package.json" "$DEST/package.json"
[ -f "$BACKEND/package-lock.json" ] && cp "$BACKEND/package-lock.json" "$DEST/package-lock.json" || true
# Full module tree (works offline). For a slimmer beta, replace with a
# staged `npm ci --omit=dev` tree — see docs/PACKAGING.md.
rsync -a --delete "$BACKEND/node_modules/" "$DEST/node_modules/"
cp "$NODE_BIN" "$DEST/node"
chmod +x "$DEST/node"

echo "engine bundled: $(du -sh "$DEST" | cut -f1) at $DEST"
