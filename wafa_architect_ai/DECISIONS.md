# Design & Architecture Decisions — Wafa Architect AI

This document tracks every technical decision and difference between the original React/Vite web prototype (`src/`) and the native macOS Flutter application (`wafa_architect_ai/`).

## 1. Project Location & Isolation
- Created the Flutter macOS app inside `wafa_architect_ai/` at the repository root so all original React/Vite files remain untouched.

## 2. Package Adjustments for Flutter 3.47.2 / Dart 3.13.2
- **`lucide_icons_flutter` (`^4.0.5`) instead of `lucide_icons` (`0.257.0`)**: In Dart 3.13 / Flutter 3.47, `IconData` is a `final class` and `lucide_icons 0.257.0` fails to compile (`LucideIconData extends IconData`). `lucide_icons_flutter` uses `const IconData(...)` directly while keeping the same Lucide glyph set.
- **`window_manager` (`^0.6.0`) native API**: Uses `WindowManager.instance.getCurrent()` and `DragToMoveArea` with `TitleBarStyle.hidden` and `isWindowControlButtonsVisible = true` to avoid the deprecated `0.5.x` bridge and preserve native macOS traffic-light buttons.
- **Bundled offline fonts (`Inter-Variable.ttf`, `FiraCode-Variable.ttf`)**: Declared locally in `pubspec.yaml` and paired with `FontVariation.weight(400/500/600)` and `FontFeature.enable('liga'/'calt')` so typography renders identically offline without requiring Google Fonts network calls.

## 3. macOS Entitlements & Sandbox
- Disabled `com.apple.security.app-sandbox` (`false`) in both `DebugProfile.entitlements` and `Release.entitlements` so `LocalWorkspaceRepository` (`dart:io`) can scan and watch the user's `~/workspaces` folder and invoke macOS `open -R` (Finder) / `open -a "Visual Studio Code"` without security-scoped bookmark prompts.
- Enabled `com.apple.security.network.client` in both Debug and Release entitlements (and `com.apple.security.network.server` in Debug) for connecting to the local Node.js + LangGraph engine on `localhost:3333`.

## 4. Design Token Alignment
- Standardized corner radii to `6`, `10`, and `14` (`WafaMetrics.radiusSmall/Medium/Large`), normalizing minor `8px`/`12px` variations seen in the React prototype's search input and popovers.
- Standardized the AI-modified file indicator dot to `accent.amber` (`#E3B766`) across both tree rows and inspector tabs.

## 5. Web-Only Prototype Features Adapted for Native macOS
- **Traffic light controls**: Replaced the React prototype's simulated HTML traffic-light circles with a `72px` leading inset (`LayoutLimits.macTrafficLightInset`) for the real native macOS window controls.
- **`FlutterDeliverablesModal` omitted**: The React prototype included a `"Dart Kit"` modal displaying static Flutter reference code; since this app *is* the native Flutter implementation, that web-only showcase modal was omitted in favor of the live Workspace Explorer & Code Inspector.
- **Hybrid `LocalWorkspaceRepository`**: Reads and watches `~/workspaces` (or `./workspaces`) via `dart:io`, and falls back cleanly to `MockWorkspaceRepository` when no local `workspaces/` directory exists yet.
- **Deterministic Session Buckets**: `MockSessionRepository` anchors sample session timestamps relative to `DateTime.now()` so `Today`, `Yesterday`, `Previous 7 Days`, and `Earlier` groups always render accurately.

## 6. Clean Architecture Networking (`dio` & `AgentCancellationToken`)
- **Replaced `http` with `dio` (`^5.11.1`)**: All HTTP calls, `/health` polling, and SSE streams use `Dio` (`DioClientFactory` in `lib/core/network/dio_client.dart`) with `ResponseType.stream` and `CancelToken`.
- **Pure-Dart Domain Cancellation**: `AgentRepository` in `domain/` accepts a pure-Dart `AgentCancellationToken` instead of `dio.CancelToken` so `domain/` and `presentation/` stay 100% free of `dio` imports; `SseAgentRepository` bridges it to `dio.CancelToken` inside `data/`.
- **Single-File Endpoint Contract**: All unverified backend routes, request keys, and SSE field names are isolated in `lib/features/engine/data/engine_config.dart` with `TODO(confirm)` markers and `useMockEngine = true` by default.

## 7. Light & Dark Theme Token Parity
- **Warm Neutral Light Surface (`WafaColors.light`)**: Complements the warm dark stone palette (`#121418`/`#E4E1D8`) with warm off-white surfaces (`bg.base #F6F5F1`, `bg.surface #ECEAE4`, `bg.elevated #FFFFFF`, `bg.hover #E3E1DA`, `bg.selected #D9E3EE`) and deep ink text (`text.primary #1A1D23`, `text.secondary #4F5460`, `text.muted #6B707C`) plus WCAG-AA darkened accents (`accent.sky #2B6CB0`, `accent.amber #B7791F`, `status.success #27794B`, `status.error #B84237`) and softer `overlayShadow` (`WafaMetrics.light`).
- **Persisted Theme Mode (`ThemeController`)**: `ThemeController` (`NotifierProvider<ThemeController, ThemeMode>`) stores `dark`/`light`/`system` in `SharedPreferences` (`wafa_architect_theme_mode_v1`), toggled via the Title Bar Sun/Moon button, Settings Appearance selector, Command Palette, or `Cmd+Shift+L`.
- **Backward Compatibility**: `buildWafaTheme()` defaults to `Brightness.dark`, while `buildWafaDarkTheme()` and `buildWafaLightTheme()` feed `MaterialApp.darkTheme` and `MaterialApp.theme`.

