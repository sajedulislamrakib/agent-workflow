import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'layout_controller.dart';

const String _kThemeModePrefsKey = 'wafa_architect_theme_mode_v1';

final themeControllerProvider =
    NotifierProvider<ThemeController, ThemeMode>(ThemeController.new);

/// Owns the application [ThemeMode] and persists it in `SharedPreferences`.
class ThemeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs?.getString(_kThemeModePrefsKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.dark,
    };
  }

  /// Updates the active theme mode and persists the choice.
  void setMode(ThemeMode mode) {
    if (state == mode) return;
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs != null) {
      unawaited(prefs.setString(_kThemeModePrefsKey, mode.name));
    }
  }

  /// Toggles between light and dark based on the currently resolved brightness.
  void toggle(Brightness effectiveBrightness) {
    setMode(
      effectiveBrightness == Brightness.dark
          ? ThemeMode.light
          : ThemeMode.dark,
    );
  }
}
