import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class NewSessionIntent extends Intent {
  const NewSessionIntent();
}

class ToggleCommandPaletteIntent extends Intent {
  const ToggleCommandPaletteIntent();
}

class ToggleSidebarIntent extends Intent {
  const ToggleSidebarIntent();
}

class ToggleExplorerIntent extends Intent {
  const ToggleExplorerIntent();
}

class FocusSearchIntent extends Intent {
  const FocusSearchIntent();
}

class ApproveBlueprintIntent extends Intent {
  const ApproveBlueprintIntent();
}

class StopGenerationIntent extends Intent {
  const StopGenerationIntent();
}

class CopyActiveFileIntent extends Intent {
  const CopyActiveFileIntent();
}

class ToggleThemeIntent extends Intent {
  const ToggleThemeIntent();
}

class ToggleSettingsIntent extends Intent {
  const ToggleSettingsIntent();
}

/// Global macOS keyboard shortcuts mapped to Intents.
Map<ShortcutActivator, Intent> buildWafaShortcuts() {
  return const {
    SingleActivator(LogicalKeyboardKey.keyN, meta: true): NewSessionIntent(),
    SingleActivator(LogicalKeyboardKey.keyK, meta: true):
        ToggleCommandPaletteIntent(),
    SingleActivator(LogicalKeyboardKey.keyB, meta: true): ToggleSidebarIntent(),
    SingleActivator(LogicalKeyboardKey.backslash, meta: true):
        ToggleExplorerIntent(),
    SingleActivator(LogicalKeyboardKey.keyF, meta: true): FocusSearchIntent(),
    SingleActivator(LogicalKeyboardKey.enter, meta: true):
        ApproveBlueprintIntent(),
    SingleActivator(LogicalKeyboardKey.escape): StopGenerationIntent(),
    SingleActivator(LogicalKeyboardKey.keyC, meta: true, shift: true):
        CopyActiveFileIntent(),
    SingleActivator(LogicalKeyboardKey.keyL, meta: true, shift: true):
        ToggleThemeIntent(),
    SingleActivator(LogicalKeyboardKey.comma, meta: true):
        ToggleSettingsIntent(),
  };
}
