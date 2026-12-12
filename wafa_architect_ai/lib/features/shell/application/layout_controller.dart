import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/widgets/wafa_toast.dart';
import '../domain/shell_models.dart';

const String _kLayoutPrefsKey = 'wafa_architect_layout_v1';
const String _kEndpointPrefsKey = 'wafa_architect_endpoint_v1';
const String _kModelIdPrefsKey = 'wafa_architect_model_id_v1';
const String _kFastModePrefsKey = 'wafa_architect_fast_mode_v1';

/// Overridden in [main] with an initialized [SharedPreferences] instance.
/// Defaults to null in isolated widget tests without disk storage.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final layoutControllerProvider =
    NotifierProvider<LayoutController, PersistedLayout>(LayoutController.new);

class LayoutController extends Notifier<PersistedLayout> {
  @override
  PersistedLayout build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    if (prefs == null) return const PersistedLayout();

    final raw = prefs.getString(_kLayoutPrefsKey);
    if (raw == null || raw.isEmpty) return const PersistedLayout();

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return PersistedLayout.fromJson(decoded);
      }
    } catch (_) {
      // Fallback to defaults if stored layout is malformed.
    }
    return const PersistedLayout();
  }

  void _save(PersistedLayout next) {
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs != null) {
      unawaited(prefs.setString(_kLayoutPrefsKey, jsonEncode(next.toJson())));
    }
  }

  void toggleSidebar() {
    _save(state.copyWith(leftOpen: !state.leftOpen));
  }

  void setSidebarOpen(bool open) {
    if (state.leftOpen == open) return;
    _save(state.copyWith(leftOpen: open));
  }

  void toggleExplorer() {
    _save(state.copyWith(rightOpen: !state.rightOpen));
  }

  void setExplorerOpen(bool open) {
    if (state.rightOpen == open) return;
    _save(state.copyWith(rightOpen: open));
  }

  void setLeftWidth(double width) {
    _save(state.copyWith(leftWidth: width));
  }

  void setRightWidth(double width) {
    _save(state.copyWith(rightWidth: width));
  }

  void setRightSplitRatio(double ratio) {
    _save(state.copyWith(rightSplitRatio: ratio));
  }

  void setRightViewMode(ExplorerViewMode mode) {
    _save(state.copyWith(rightViewMode: mode));
  }
}

final modelContextProvider =
    NotifierProvider<ModelContextController, ModelContextConfig>(
        ModelContextController.new);

class ModelContextController extends Notifier<ModelContextConfig> {
  @override
  ModelContextConfig build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final savedEndpoint = prefs?.getString(_kEndpointPrefsKey);
    final savedModelId = prefs?.getString(_kModelIdPrefsKey);
    final savedFastMode = prefs?.getBool(_kFastModePrefsKey) ?? false;
    final modelId = (savedModelId != null && savedModelId.isNotEmpty)
        ? savedModelId
        : kDefaultModelId;
    return ModelContextConfig(
      endpoint: (savedEndpoint != null && savedEndpoint.isNotEmpty)
          ? savedEndpoint
          : 'localhost:3333',
      modelId: modelId,
      model: modelPresetForId(modelId).label,
      fastMode: savedFastMode,
    );
  }

  void update(ModelContextConfig next) {
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs != null) {
      unawaited(prefs.setString(_kEndpointPrefsKey, next.endpoint));
      unawaited(prefs.setString(_kModelIdPrefsKey, next.modelId));
      unawaited(prefs.setBool(_kFastModePrefsKey, next.fastMode));
    }
  }
}

final toastControllerProvider =
    NotifierProvider<ToastController, List<WafaToastItem>>(ToastController.new);

class ToastController extends Notifier<List<WafaToastItem>> {
  final Map<String, Timer> _timers = {};

  @override
  List<WafaToastItem> build() {
    ref.onDispose(() {
      for (final t in _timers.values) {
        t.cancel();
      }
      _timers.clear();
    });
    return const [];
  }

  void push(String message, [WafaToastTone tone = WafaToastTone.info]) {
    final id = 'toast-${DateTime.now().microsecondsSinceEpoch}';
    final nextItem = WafaToastItem(id: id, message: message, tone: tone);
    final kept = state.length >= 3 ? state.sublist(state.length - 2) : state;
    state = [...kept, nextItem];

    _timers[id] = Timer(const Duration(milliseconds: 3200), () {
      dismiss(id);
    });
  }

  void dismiss(String id) {
    _timers.remove(id)?.cancel();
    state = state.where((t) => t.id != id).toList(growable: false);
  }
}
