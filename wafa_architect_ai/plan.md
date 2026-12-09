# Plan: Dual Dark/Light Theme System & Theme Toggle

## 1. Purpose of the Plan
Add a complete **Light Theme** (`WafaColors.light` + `WafaMetrics.light` + `buildWafaLightTheme()`) grounded in the existing Wafa design token architecture, wire a persisted `ThemeMode` toggle (`Dark` / `Light` / `System`) across the Title Bar, Settings Modal, Command Palette (`Cmd+K`), and keyboard shortcut (`Cmd+Shift+L`), and ensure all widgets, syntax highlighting, and overlays adapt seamlessly with WCAG AA contrast.

## 2. Light Theme Design Tokens (`WafaColors.light` & `WafaMetrics.light`)
Warm alabaster-slate surfaces paired with deep charcoal ink and accessible darker-hue accents (preserving the exact warm editorial aesthetic without pure-white glare):
- `bgBase`: `#F6F5F1` (canvas)
- `bgSurface`: `#ECEAE4` (sidebar & explorer)
- `bgElevated`: `#FFFFFF` (cards, composer, modals, popovers)
- `bgHover`: `#E3E1DA`
- `bgSelected`: `#D9E3EE`
- `borderSubtle`: `#DAD7CE`
- `borderStrong`: `#B9B5AA`
- `textPrimary`: `#1A1D23`
- `textSecondary`: `#4F5460`
- `textMuted`: `#6B707C`
- `accentSky`: `#2B6CB0`
- `accentAmber`: `#B7791F`
- `statusSuccess`: `#27794B`
- `statusError`: `#B84237`
- `overlayShadow` (light): softer `Color(0x1F000000)` blur 24, offset `(0, 8)`.

## 3. Full Paths of New Files to Create
- `wafa_architect_ai/lib/features/shell/application/theme_controller.dart` — Riverpod `NotifierProvider<ThemeController, ThemeMode>` persisted in `SharedPreferences` (`wafa_architect_theme_mode_v1`) with `toggle()`, `setMode(ThemeMode)`, and cycle support.
- `wafa_architect_ai/test/theme_toggle_test.dart` — Widget & unit tests verifying dark/light token values, `ThemeController` persistence, Title Bar toggle, Settings appearance switcher, Command Palette theme action, and zero layout overflows in Light mode.

## 4. Full Paths of Existing Files to Update
- `wafa_architect_ai/lib/core/theme/wafa_colors.dart` — Add `static const WafaColors light`.
- `wafa_architect_ai/lib/core/theme/wafa_metrics.dart` — Add `static const WafaMetrics light` with light-tuned `overlayShadow`.
- `wafa_architect_ai/lib/core/theme/wafa_theme.dart` — Refactor into `buildWafaTheme({Brightness brightness = Brightness.dark})`, `buildWafaDarkTheme()`, and `buildWafaLightTheme()` (preserving `buildWafaTheme()` signature compatibility).
- `wafa_architect_ai/lib/core/widgets/wafa_button.dart` — Ensure `WafaButtonVariant.primary` hover color adapts cleanly to both dark and light brightness.
- `wafa_architect_ai/lib/core/constants/wafa_shortcuts.dart` — Add `ToggleThemeIntent` (`Cmd+Shift+L`).
- `wafa_architect_ai/lib/main.dart` — Convert `WafaArchitectApp` to `ConsumerWidget`, passing `theme: buildWafaLightTheme()`, `darkTheme: buildWafaDarkTheme()`, and `themeMode: ref.watch(themeControllerProvider)`.
- `wafa_architect_ai/lib/features/shell/presentation/title_bar.dart` — Add Sun/Moon quick theme toggle icon button (`WafaButtonVariant.icon`, tooltip + `Cmd+Shift+L`).
- `wafa_architect_ai/lib/features/shell/presentation/settings_modal.dart` — Add `APPEARANCE` (`Dark` / `Light` / `System`) segmented selector and `Cmd+Shift+L` shortcut entry.
- `wafa_architect_ai/lib/features/shell/presentation/wafa_shell_screen.dart` — Wire `ToggleThemeIntent`, Title Bar theme toggle callback, Command Palette `"Toggle Light / Dark Theme"` action, and Settings `themeMode` selection.
- `wafa_architect_ai/DECISIONS.md` & `wafa_architect_ai/README.md` — Document light theme token palette and theme toggle shortcuts.

## 5. Testing & Verification Plan
- Unit tests: `ThemeController` default, toggle, explicit set, and `SharedPreferences` reload.
- Widget tests: Title Bar button switches `Theme.of(context).brightness` between dark and light; Settings modal switches `Dark`/`Light`/`System`; Command Palette action toggles theme; full `WafaShellScreen` renders cleanly in Light mode with 0 overflows.
- Verification gate: `flutter analyze` (0 issues), `flutter test`, and `flutter build macos --debug` + launch check.

## 6. Expected Outcome
Wafa Architect AI supports both its signature low-glare Dark theme and a cohesive warm-parchment Light theme with instant, persisted toggling from the Title Bar, Settings modal, Command Palette, and `Cmd+Shift+L`.
