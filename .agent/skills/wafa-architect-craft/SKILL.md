---
name: wafa-architect-craft
description: Master workflow, Feature-First Clean Architecture, SOLID, Design System (WafaTheme), Modern Dart 3 conventions, naming rules, a11y, and plan.md archival protocol for Wafa Architect AI.
---

# Wafa Architect AI Engineering & Plan-First Workflow

Always activate and follow this skill when generating plans, adding features, refactoring layers, or writing Dart/Flutter code in `wafa_architect_ai/`.

## 1. Mandatory Plan-First & Permission Gate
- **Triage rule:**
  - *Small, isolated fix with no cross-feature risk:* apply cleanly when requested and permitted.
  - *Cross-feature refactor, dependency change, or new capability:* create an organized plan first and confirm before modifying application code.
- **`plan.md` & `app_documents/` Protocol:**
  1. Check root `plan.md`. If an existing plan is present, archive it into `app_documents/<feature_name>_plan.md` first to preserve history.
  2. Write the new plan in `plan.md` containing:
     - Purpose of the plan
     - Full paths of new files to create
     - Full paths of existing files to update
     - Domain / Dio contract changes (if applicable)
     - Testing plan
     - Expected outcome
  3. Present open questions or architectural trade-offs and wait for approval before executing phased changes.

## 2. Clean Architecture, SOLID & Single Source of Truth
- **Feature-First Clean Architecture:** Organize every feature under `lib/features/<feature>/` into `domain/`, `data/`, `application/`, and `presentation/`. Keep `domain/` and `presentation/` free of `dio`, `dart:io` HTTP, or `shared_preferences` implementation details.
- **SOLID & DRY:** Never duplicate visual chrome or domain logic. Extract shared UI to `lib/core/widgets/` and shared pure helpers to `lib/core/utils/` or `lib/core/domain/`. Keep widget files modular (`<= 250 lines`).
- **Single Source of Truth:** All colors, spacing, radii, typography, and motion timings come from `WafaColors`, `WafaMetrics`, `WafaTypography`, and `buildWafaTheme()`. Zero hardcoded hex values, font sizes, or magic spacings.

## 3. Mandatory Dart 3 Coding Standards & Naming Rules
- **Classes, `typedef`s, `enum`s, `extension`s:** `UpperCamelCase`
- **Functions, methods, variables, parameters, constants:** `lowerCamelCase` (prefer `lowerCamelCase` for new `const` identifiers; avoid `SCREAMING_CAPS`)
- **Files, directories, packages:** `lowercase_with_underscore`
- **Private members:** `_lowerCamelCase`
- **Booleans & boolean-returning functions:** Prefix with `is`, `has`, `can`, or `should` (e.g., `isStreaming`, `hasError`, `canSend`, `shouldAutoScroll`).
- **Short doc comments:** Write a concise `///` comment before every public class, function, and method explaining its purpose.
- **Pure `build()`:** Never trigger side effects (network calls, disk writes, controller mutations, dialogs/toasts directly) inside `build()`.
- **`const` everywhere:** Apply `const` constructors and `const` child widgets wherever possible.
- **100% Modern Dart 3:** Use `sealed` classes (`AgentEvent`, `Failure`, `Either<L, R>`), enhanced `enum`s, exhaustive `switch` expressions, pattern matching, and records cleanly.

## 4. Accessibility & Security Invariants
- **a11y:** Enforce WCAG AA contrast, visible `accentSky` focus rings, explicit `Semantics` labels on icon buttons and rows, and `MediaQuery.disableAnimationsOf(context)` support.
- **Security:** Validate `workspaces/` file paths against directory traversal, keep `engine_config.dart` as the single endpoint config, and never log secrets or workspace contents.

## 5. Verification Gate After Approved Changes
Run in order inside `wafa_architect_ai/`:
1. `flutter pub get` (if dependencies changed)
2. `flutter analyze` — must report **0 issues, warnings, or lint errors**.
3. `flutter test` — all unit and widget tests must pass.
4. `flutter build macos --debug` (or `flutter run -d macos`) when native/window/entitlement/shell changes are made.
