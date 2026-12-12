# DevTools Verification Runbook — Wafa Architect AI (macOS)

Single source of truth for profiling/hardening checks. Pair with
`docs/BACKEND_API_SPEC.md` and `docs/FLUTTER_UI_SPEC.md`. All commands run
from `wafa_architect_ai/` unless noted. Engine must be live on
`http://localhost:3333` for network checks (`GET /api/health` → 200).

## 0. Static gate (no app launch)

```bash
flutter analyze        # expect: No issues found!
flutter test           # expect: All tests passed!
```

Layout regressions are pinned by `test/layout_safety_test.dart` (shell at
1200×800 minimum window, SettingsScreen at 1000×700 in every category,
model popover open). Any new pane/popover must be pumped there first.

## 1. Launch in profile mode + attach DevTools

Debug builds distort frame timings — always profile with `--profile`:

```bash
flutter run --profile -d macos
# in the terminal output, open the DevTools URL it prints, e.g.
# http://127.0.0.1:9100?uri=http://127.0.0.1:<port>/...
```

Alternatively open DevTools standalone and connect to the VM service:

```bash
dart devtools
```

## 2. Inspector (layout safety / overflows)

1. DevTools → **Inspector** tab. Enable **Show layout boundaries** and
   **Highlight flex overflows** (debug banner menu in the app also works).
2. Resize the window to the app minimum **1200×800**, open **both** panes
   (sidebar + explorer), then open **Settings (Cmd+,)**.
3. Click the suspect widget in the inspector tree; check the
   **Constraints** panel: every `Row`/`Column` child that can grow text
   must sit in `Expanded`/`Flexible`, and every scrollable must have a
   bounded height (ListView inside Column needs `Expanded` or a
   `ConstrainedBox` maxHeight).
4. Overflowed flexes paint yellow/black stripes and log
   `A RenderFlex overflowed by N pixels` to the console — zero tolerated.

Fix pattern used across the app (`context.wafaMetrics` tokens only):

- Long labels → `Flexible(child: Text(..., maxLines: 1, overflow: TextOverflow.ellipsis))`.
- Button rows that can't fit → `Wrap(spacing, runSpacing)` instead of `Row`.
- Shared kit (`WafaButton`, `WafaChip`) shrinks labels only under bounded
  constraints (LayoutBuilder); never add `Flexible` in unbounded `Wrap`s.

## 3. Performance overlay (frame budget)

1. DevTools → **Performance** tab → **Timeline**. Start recording.
2. Send a chat prompt against the live engine and let a long answer
   stream (~30s). Also type in the sidebar search and the model-selector
   search during the stream.
3. Acceptance: frames stay ≤16.6ms (60fps) with no raster jank spikes;
   the timeline shows `ChatCanvas`/`AssistantMessageColumn` rebuilds
   during streaming, but no `SessionsSidebar`/`WafaTitleBar` rebuilds.
   (By construction: SSE tokens coalesce to one update per 16ms in
   `ChatTurn.flushTokens`, and shell panes watch narrow slices —
   `shell_panes.dart`, `shell_canvas_pane.dart`, `shell_title_pane.dart`.)
4. Rebuild counts: DevTools → Performance → **Rebuilds** (or shake-menu
   "track widget rebuilds" in debug). Sidebar/title bar should stay flat
   while tokens stream.

## 4. CPU Profiler (top-down hot spots)

1. DevTools → **Performance** tab → **CPU Profiler** → record while:
   streaming a long answer, toggling threads in the sidebar, filtering
   the model selector (live engine registers 400+ models), opening
   Settings → Models.
2. Acceptance: no app-code method dominates (>10% self time). Watch for
   `groupModelsByProvider`/`modelMatchesSearch` (expected cheap,
   O(models)) and markdown parsing of the streaming message (expected
   hottest while tokens land; bounded by the 16ms coalescing window).
3. If a spike appears, fix by narrowing provider watches or making the
   list lazy (`ListView.builder`) — the model popover/explorer and the
   chat timeline are already builder-based.

## 5. Network (endpoints, timeouts, cancellation)

1. DevTools → **Network** tab → record. Exercise: engine health (⚪ pill
   in title bar), `GET /api/sessions`, `GET /api/sessions/:id` (sidebar
   thread click), `GET /api/project/tree`, `POST /api/chat/stream`
   (SSE — shows as one long-lived request), model select/test.
2. Timeouts (spec §6, all in `lib/core/network/api_endpoints.dart` +
   `dio_client.dart`): connect 15s, send 30s, receive 5min (SSE),
   health poll 3s.
3. Cancellation: press **Esc / Stop** mid-stream — the
   `POST /api/chat/stream` request must terminate immediately (proves
   `CancelToken` binding; no leaked sockets in DevTools → Network).
4. Offline: stop the engine (`lsof -ti:3333 | xargs kill`) → title pill
   shows “Engine offline” + Retry; workspace/sessions stay usable.
   Restart engine → auto-retry recovers without app restart.
5. Quick endpoint smoke without the app:

```bash
curl -s http://localhost:3333/api/health
curl -s http://localhost:3333/api/models | python3 -c "import json,sys; d=json.load(sys.stdin); print(len(d['models']))"
```

## 6. Memory

1. DevTools → **Memory** tab (profile run). Snapshot heap before opening
   Settings, after visiting every Settings category, and after closing.
2. Acceptance: heap returns near baseline after navigation; no growth
   trend across repeated open/close of the model popover, provider
   explorer, and Settings.
3. Common leak sources to re-check when adding features:
   `TextEditingController`/`ScrollController`/`FocusNode`/
   `AnimationController` not disposed by their owning `State`;
   `Timer`/`StreamSubscription` not cancelled (SSE stream sub in
   `ChatController`, timers in `ChatTurn` token flush,
   `EngineController` retry, toast timers).
4. Diff snapshots by `Navigator`/`OverlayPortal` closures if growth
   persists (popovers/dialogs are the usual suspects).

## 7. App size

`--analyze-size` requires a **release** build (profile is rejected):

```bash
flutter build macos --release --analyze-size
# baseline 2026-12-11: app 59 MB; Frameworks 58 MB (Flutter engine);
# Dart AOT: package:wafa_architect_ai ~944 KB,
# re_highlight ~2 MB, markdown ~113 KB, dio ~59 KB.
dart devtools --appSizeBase=/Users/<you>/.flutter-devtools/macos-code-size-analysis_<n>.json
```

Profile-mode fidelity check (no size breakdown):

```bash
flutter build macos --profile   # expect: ✓ Built .../Profile/wafa_architect_ai.app
```

Size rules: bundled Inter/FiraCode fonts only (no `google_fonts`
runtime fetching); no unused dependencies (check:
`grep -rn "^import.*<pkg>" lib test` before adding any package).
Dominant cost is the Flutter engine itself — app-code growth shows up
under `package:wafa_architect_ai` in the DevTools App Size tab.

## 8. Incremental hardening when adding features

For each new feature, in order:

1. Pump it in `test/layout_safety_test.dart` at 1200×800 (and 1000×700
   for Settings) — zero overflows.
2. If it consumes streams/search input, give it a narrow provider watch;
   never `ref.watch` a whole controller in the shell or a wide pane.
3. Long lists → `ListView.builder` with `ValueKey` per item id.
4. Every controller/subscription/timer owned by a `State` disposed in
   `dispose()`; every notifier timer cancelled in `ref.onDispose`.
5. Re-run §0 gate, then §3–§4 spot-checks against the live engine.
