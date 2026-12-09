---
name: new-screen-checklist
description: Checklist ensuring every new Wafa Architect AI pane, modal, or widget reuses WafaTheme tokens, supports all desktop states, keyboard shortcuts, a11y, and widget tests.
---

# New Screen & Component Checklist (macOS Desktop)

1. **Design System Reuse:**
   - Read colors strictly via `context.wafaColors` (`WafaColors`), spacing/radii/motion via `context.wafaMetrics` (`WafaMetrics`), and text styles via `context.wafaType` (`WafaTypography`).
   - Compose UI using shared kit widgets in `lib/core/widgets/` (`WafaButton`, `WafaChip`, `WafaStatusPill`, `WafaToolBadge`, `WafaSearchField`, `WafaEmptyState`, `WafaSkeletonLine`, `WafaToastStack`, `WafaCodeBlock`).
   - Zero hardcoded colors, font sizes, or magic spacings.
2. **Feature Architecture & Modularity:**
   - Place UI in `lib/features/<feature>/presentation/<name>.dart` and keep each file modular (`<= 250 lines`).
   - Keep `build()` pure with no inline `Dio` calls, file I/O, or side effects.
3. **Desktop Ergonomics & Accessibility:**
   - Verify layout inside `1200x800` minimum window bounds and `520px` minimum center canvas without `RenderFlex` overflow.
   - Add `Semantics` labels to icon-only buttons and custom controls, visible `accentSky` focus rings, keyboard navigation (`Shortcuts` / `Actions` / `FocusNode`), and `MediaQuery.disableAnimationsOf(context)` support.
4. **All States & Tests:**
   - Support loading skeletons, empty states, error + retry states, offline engine states, and streaming states cleanly.
   - Add widget tests covering interactions, keyboard shortcuts, and state transitions, and verify `flutter analyze` (0 issues) + `flutter test`.
