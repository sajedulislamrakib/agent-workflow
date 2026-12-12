import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges to the native macOS `NSOpenPanel` directory picker through the
/// `wafa_architect/directory` method channel.
///
/// Using a native channel keeps the app dependency-free while still offering
/// the same UX as `file_selector.getDirectoryPath()`.
class DirectoryPicker {
  const DirectoryPicker();

  static const MethodChannel _channel = MethodChannel(
    'wafa_architect/directory',
  );

  /// Returns the selected absolute POSIX path, or `null` if cancelled /
  /// unavailable (web, tests, or a platform without the channel).
  /// Returns the selected file's absolute POSIX path, or `null` if
  /// cancelled/unavailable. Used by Drive upload (Phase 3).
  Future<String?> pickFile() async {
    if (kIsWeb) return null;
    try {
      final selected = await _channel.invokeMethod<String>('pickFile');
      if (selected == null || selected.isEmpty) return null;
      return selected;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<String?> pickDirectory({String? initialDirectory}) async {
    if (kIsWeb) return null;
    try {
      final selected = await _channel.invokeMethod<String>('pickDirectory', {
        'initialDirectory': initialDirectory,
      });
      if (selected == null || selected.isEmpty) return null;
      return selected;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
