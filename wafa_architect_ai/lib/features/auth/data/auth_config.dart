import 'package:flutter/foundation.dart';

/// Compile-time Supabase Auth configuration (BYOK-style, never hardcoded).
///
/// Values are injected at build/run time, e.g.:
///   flutter run -d macos \
///     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// The anon key is designed to be public (Row Level Security protects data);
/// it is still kept out of git by using dart-define instead of source edits.
/// The service-role key must NEVER appear here — it stays in backend `.env`.
abstract final class AuthConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// True only when both values were provided at build time.
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Backend auth gate state is read from `/api/health?detail=full`
  /// (`dependencies.authGateEnabled`). The app only forces login when the
  /// backend reports the gate is ON, so local Mac development (gate OFF)
  /// keeps working with zero login friction.
  static const bool forceLoginInDebug = bool.fromEnvironment(
    'WAFA_FORCE_LOGIN',
    defaultValue: false,
  );

  static void debugLogMissing() {
    if (kDebugMode && !isConfigured) {
      debugPrint(
        '[Auth] SUPABASE_URL / SUPABASE_ANON_KEY not set via --dart-define; '
        'login disabled, local open mode assumed.',
      );
    }
  }
}
