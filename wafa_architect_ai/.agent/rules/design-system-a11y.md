---
description: Enforce Wafa Architect AI design tokens, keyboard-first macOS shortcuts, WCAG AA contrast, and accessibility invariants.
globs:
  - "wafa_architect_ai/lib/core/theme/**"
  - "wafa_architect_ai/lib/core/widgets/**"
  - "wafa_architect_ai/lib/features/*/presentation/**"
---

# Design System & Accessibility Rules

1. **Single Source of Truth:**
   - Read all colors via `context.wafaColors` (`WafaColors`), spacing/radii/motion via `context.wafaMetrics` (`WafaMetrics`), and text styles via `context.wafaType` (`WafaTypography`).
   - Zero hardcoded hex colors (`Color(0x...)`), magic font sizes, or ad-hoc spacing numbers inside widgets.
2. **Shared Kit Reuse:**
   - Compose UI with `WafaButton`, `WafaChip`, `WafaStatusPill`, `WafaToolBadge`, `WafaSearchField`, `WafaEmptyState`, `WafaSkeletonLine`, `WafaToastStack`, and `WafaCodeBlock`.
3. **Accessibility & Motion:**
   - Maintain WCAG AA contrast, visible `accentSky` focus rings on keyboard focusable controls, and explicit `Semantics` labels on all icon-only buttons and interactive rows.
   - Honor `MediaQuery.disableAnimationsOf(context)` (`WafaMetrics.motionOrZero`) for transitions, soft-pulsing badges, spinners, carets, and skeleton shimmers.
4. **Desktop Geometry & Shortcuts:**
   - Enforce minimum `1200x800` window bounds, `>= 520px` center chat canvas, and keyboard-first shortcuts (`Cmd+N`, `Cmd+K`, `Cmd+B`, `Cmd+\`, `Cmd+F`, `Cmd+Enter`, `Esc`, `Cmd+Shift+C`).
