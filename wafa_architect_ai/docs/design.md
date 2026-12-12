# Wafa Architect AI — Design System Reference

> Canonical reference for the visual language of the native macOS Flutter client.
> Every widget must source colors, spacing, radii, motion, and typography from
> these tokens — **zero hardcoded hex values, pixel spacing, or radii**.
>
> Source of truth (code): `lib/core/theme/` and `lib/core/constants/layout_limits.dart`.
> Related docs: [`UI_MIGRATION_PLAN.md`](./UI_MIGRATION_PLAN.md) · `../DECISIONS.md`.

---

## 1. Design Philosophy

- **Calm, low-glare, engineering-grade.** Warm neutral surfaces, 1px subtle
  borders, restrained accent use.
- **Three `ThemeExtension`s** (`WafaColors`, `WafaMetrics`, `WafaTypography`) are the
  only visual constants. Access via `context.wafaColors`, `context.wafaMetrics`,
  `context.wafaType`.
- **Light + Dark parity** with persisted `ThemeMode` (`dark`/`light`/`system`).
- **Keyboard-first, a11y-aware:** WCAG AA contrast, visible `accentSky` focus rings,
  `Semantics` labels on icon buttons/rows, and `MediaQuery.disableAnimationsOf`
  respected everywhere.

---

## 2. Color Tokens — `WafaColors`

`lib/core/theme/wafa_colors.dart` — `ThemeExtension<WafaColors>` with
`dark`, `light` constructors and `tintFill(accent)` / `tintBorder(accent)` helpers
(14% fill, 30% border).

| Token | Dark | Light | Role |
|---|---|---|---|
| `bgBase` | `#121418` | `#F6F5F1` | app canvas |
| `bgSurface` | `#181B20` | `#ECEAE4` | sidebar / explorer / panels |
| `bgElevated` | `#1E222A` | `#FFFFFF` | cards, composer, modals, popovers |
| `bgHover` | `#232833` | `#E3E1DA` | hover fills |
| `bgSelected` | `#28303D` | `#D9E3EE` | selected rows/tabs |
| `borderSubtle` | `#252A34` | `#DAD7CE` | default 1px borders |
| `borderStrong` | `#343B48` | `#B9B5AA` | focused/raised borders |
| `textPrimary` | `#E4E1D8` | `#1A1D23` | primary ink |
| `textSecondary` | `#A8A59B` | `#4F5460` | secondary ink |
| `textMuted` | `#6F7480` | `#6B707C` | hints, meta, disabled |
| `accentSky` | `#7CB4E6` | `#2B6CB0` | primary accent, focus, running |
| `accentAmber` | `#E3B766` | `#B7791F` | AI-changed files, warnings |
| `statusSuccess` | `#8DBE9B` | `#27794B` | done / success |
| `statusError` | `#D98B80` | `#B84237` | failures / offline |

**Usage conventions**
- AI-changed file indicator dot + `new` tag = `accentAmber` (tree rows + inspector tabs).
- Running tools / streaming caret / focused composer border = `accentSky`.
- Failed tools / engine-offline / destructive = `statusError` with tint fill+border.
- Never hardcode a `Color(...)` in a widget; use a token or `tintFill`/`tintBorder`.

---

## 3. Metrics & Motion — `WafaMetrics`

`lib/core/theme/wafa_metrics.dart` — `ThemeExtension<WafaMetrics>`; `light` variant
overrides only `overlayShadow` (softer).

### Spacing (4pt grid)
| Token | Value |
|---|---|
| `sp4` | 4 |
| `sp8` | 8 |
| `sp12` | 12 |
| `sp16` | 16 |
| `sp20` | 20 |
| `sp24` | 24 |
| `sp32` | 32 |

Half-step expressions like `sp4 / 2` and `sp12 + sp4 / 2` are used to reach 2/6/14
without new tokens.

### Radii
| Token | Value | Applied to |
|---|---|---|
| `radiusSmall` | 6 | buttons, chips, tool badges, tree rows, session rows, tags |
| `radiusMedium` | 10 | cards, popovers, toasts, activity timeline, code blocks |
| `radiusLarge` | 14 | composer, blueprint card, command palette, modals, user bubbles |

### Sizing / chrome
`titleBarHeight` 48 · `controlHeight` 32 · `compactHeight` 28 · `iconSm` 14 ·
`iconMd` 16 · `dotSize` 6 · `borderWidth` 1 · `accentBarWidth` 2.

### Motion
| Token | Value |
|---|---|
| `motionFast` | 120ms |
| `motionStandard` | 150ms |
| `motionSlow` | 180ms |
| `pulseDuration` | 1200ms |

All durations are ease-out and must be routed through
`metrics.motionOrZero(context, d)` so OS "Reduce motion" collapses them to zero.

### Elevation
`overlayShadow` — dark `0x59000000` blur 24 offset (0,8); light `0x1F000000` blur 24
offset (0,8). Used by modals, popovers, command palette, slide-over drawer.

---

## 4. Typography — `WafaTypography`

`lib/core/theme/wafa_typography.dart` — built via `WafaTypography.fromColors(colors)`.
Bundled **offline** fonts (no network): `Inter` (variable) + `FiraCode` (variable,
ligatures on via `FontFeature.enable('liga'/'calt')`); weights via
`FontVariation.weight`.

| Style | Family | Size | Weight | Height | Use |
|---|---|---|---|---|---|
| `title` | Inter | 18 | 600 | 1.3 | screen/section titles |
| `heading` | Inter | 15 | 600 | 1.4 | H2/H3, card headings |
| `sectionLabel` | Inter | 11 | 600 | 1.3 | uppercase micro-labels (letterSpacing 0.66) |
| `body` | Inter | 14 | 400 | 1.6 | prose / message body |
| `bodyMedium` | Inter | 13 | 500 | 1.35 | UI labels with emphasis |
| `uiLabel` | Inter | 12 | 500 | 1.35 | controls |
| `small` | Inter | 12 | 400 | 1.45 | metadata |
| `micro` | Inter | 11 | 500 | 1.3 | hints, timestamps, badges |
| `code` | FiraCode | 13 | 400 | 1.6 | code viewport |
| `codeSmall` | FiraCode | 11.5 | 400 | 1.5 | inline code, tabs, chips |

Tabular figures (`FontFeature.tabularFigures()`) are used for numeric/timestamp UI.

---

## 5. Theme Wiring — `wafa_theme.dart`

- `buildWafaTheme({Brightness brightness})` is the single builder; `buildWafaDarkTheme()`
  and `buildWafaLightTheme()` wrap it.
- Sets Material 3 `ColorScheme` (primary `accentSky`, secondary `accentAmber`,
  error `statusError`), `TextSelectionTheme`, `focusColor`/`hoverColor`,
  `NoSplash.splashFactory`, a 6px `scrollbarTheme`, and a tokenized `tooltipTheme`.
- Registers `[colors, metrics, typography]` as `extensions`.
- `WafaThemeContext` extension exposes `context.wafaColors` / `.wafaMetrics` / `.wafaType`.

---

## 6. Layout System

`lib/core/constants/layout_limits.dart`:

| Token | Value | Meaning |
|---|---|---|
| `minWindowWidth` / `minWindowHeight` | 1200 / 800 | macOS min window |
| `macTrafficLightInset` | 72 | leading inset for native controls |
| `leftMin/Max/Default` | 220 / 360 / 280 | sessions sidebar |
| `rightMin/Max/Default` | 320 / 560 / 380 | explorer / inspector |
| `centerMin` | 520 | conversational canvas min |
| `chatMaxWidth` | 760 | prose column cap |
| `commandPaletteWidth` / `slideOverInspectorWidth` | 560 | overlays |
| `splitMin/Max/Default` | 0.22 / 0.78 / 0.44 | vertical tree/code split |
| `dividerThickness` / `dividerHandleBuffer` | 3 / 2 | pane dividers |

Shell = `multi_split_view` three-pane (sidebar · canvas · explorer), with a 560px
`SlideOverInspectorDrawer` when the explorer is collapsed.

---

## 7. Shared Widget Kit — `core/widgets/`

Reuse before creating new widgets (`export`ed from `widgets.dart`):

| Widget | Purpose |
|---|---|
| `WafaButton` | variants `primary` / `secondary` / `ghost` / `icon`; `compact`, `active`, `icon`, `tooltip`, `shortcut`, `semanticLabel`, `foregroundOverride`, `borderColorOverride` |
| `WafaChip` | tones `neutral` / `sky` / `amber` / `success`; optional remove |
| `WafaStatusPill` | engine connected/offline + Retry |
| `WafaToolBadge` | queued / running (pulse) / done / failed; clickable file; details |
| `WafaSearchField` | tokenized search input |
| `WafaEmptyState` | icon + title + description + action (compact variant) |
| `WafaSkeletonLine` | shimmer loaders |
| `WafaToastStack` | max 3 transient toasts (info/success/warning/error), 3.2s auto-dismiss |
| `WafaCodeBlock` | code block with language + optional inspector/file header |
| `WafaTooltip` | consistent tooltip wrapper |
| `WafaAvatarMark` | assistant avatar mark |

---

## 8. Accessibility & Interaction

- WCAG AA contrast on both themes; darkened accents in light mode.
- Focus rings use `accentSky`; `Semantics(button:, label:)` on icon-only controls.
- Honor `MediaQuery.disableAnimationsOf(context)` for every animation (pulse,
  spin, caret, transitions, auto-scroll).
- Keyboard shortcuts (`buildWafaShortcuts()`): `Cmd+N`, `Cmd+K`, `Cmd+B`, `Cmd+\`,
  `Cmd+F`, `Cmd+Enter`, `Esc`, `Cmd+Shift+C`, `Cmd+Shift+L`.
- Right-click menus (tree rows): Copy path · Reveal in Finder · Open in VS Code.

---

## 9. Design Rules (Do / Don't)

- **Do** read every value from `context.wafa*` tokens.
- **Do** keep widgets ≤ 250 lines (prefer ≤ 150 for leaf widgets).
- **Do** keep `build()` pure and use `const` wherever possible.
- **Don't** introduce new hex colors, spacing literals, or radii — extend the tokens.
- **Don't** add `dio` imports to `domain/` or `presentation/`.
- **Don't** hardcode fonts; use `WafaTypography` styles (offline Inter + FiraCode).
