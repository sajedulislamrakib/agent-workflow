# Packaging & Distribution (Phase 5)

How a stranger installs Wafa Architect AI: drag the DMG app to Applications,
open it, and the bundled Node engine auto-starts (`ProcessEngineSupervisor`
bundled launch plan → `Contents/Resources/engine/node dist/server.js`).
No terminal, no separate backend clone, no system Node required.

## Build a beta DMG

```bash
scripts/package_macos_beta.sh release   # default
# or, for a quick local check without a full release build:
scripts/bundle_engine.sh build/macos/Build/Products/Debug/wafa_architect_ai.app
```

Scripts:

- `scripts/verify.sh` — one gate: `flutter analyze` + `flutter test` +
  backend `tsc --noEmit` + backend smoke (starts engine + Ollama, tears down).
- `scripts/bundle_engine.sh <app> [backend-dir]` — builds the backend
  (`npm run build` → `dist/`), stages `dist/`, `package.json`, the full
  `node_modules/` tree, and the current Node binary into
  `<app>/Contents/Resources/engine/`. Override the binary with `WAFA_NODE_BIN`.
  The backend repo defaults to `~/Developer/Company/wafa-architect-ai`
  (`WAFA_BACKEND_DIR` overrides).
- `scripts/package_macos_beta.sh [release|debug]` — Flutter build +
  bundle + sign + DMG. Signing identity via `CODESIGN_IDENTITY`
  (default `-` = ad-hoc, local verification only).

## Signing & notarization

- Entitlements already ship `network.client`, `network.server`, and
  user-selected file access with **sandbox off** (`macos/Runner/*.entitlements`).
  That is required for spawning the child engine and opening arbitrary
  project folders, and it means **Developer ID distribution, not the Mac
  App Store**.
- With a Developer ID certificate installed:
  `CODESIGN_IDENTITY="Developer ID Application: … (TEAMID)" scripts/package_macos_beta.sh release`
- Notarize + staple:
  `NOTARIZE=1 APPLE_ID=… APPLE_TEAM_ID=… APPLE_APP_PASSWORD=… scripts/package_macos_beta.sh release`
  (app/password credential from App Store Connect → Sign In and Security).

## Known limits (beta)

- The bundled engine carries the full backend `node_modules/` (~180 MB) plus
  the Node runtime; the DMG is correspondingly large. A slimmer beta can
  stage `npm ci --omit=dev` output instead (see `bundle_engine.sh`).
- API keys entered in Settings are sent once to the local bundled engine and
  stored by it under `~/.wafa-architect/models.json` (mode `0600`); prefer the
  env-var field so secrets stay in the user’s shell environment.
- First run: the welcome screen’s “Check local Ollama” card detects a local
  Ollama install and prints the pull command; cloud providers work via
  Settings → Models → Add custom provider without Ollama.
