import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure persistence for the Supabase session access token.
///
/// Uses the OS keychain/keystore (macOS Keychain on Mac, DPAPI on Windows,
/// libsecret on Linux) via flutter_secure_storage — never SharedPreferences,
/// never plain files. The token is a short-lived JWT; refresh tokens are
/// managed by supabase_flutter's own session storage.
abstract final class AuthTokenStore {
  static const String _accessTokenKey = 'wafa_auth_access_token';
  static const String _userEmailKey = 'wafa_auth_user_email';

  // v11 defaults are already strong (AES-GCM + KeyStore/Keychain/libsecret/
  // DPAPI per platform). Only pin Apple accessibility to this-device-only.
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked),
    mOptions: MacOsOptions(accessibility: KeychainAccessibility.unlocked),
    lOptions: LinuxOptions(),
    wOptions: WindowsOptions(),
  );

  static Future<void> saveSession({
    required String accessToken,
    required String? email,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    if (email != null && email.isNotEmpty) {
      await _storage.write(key: _userEmailKey, value: email);
    }
  }

  static Future<String?> readAccessToken() =>
      _storage.read(key: _accessTokenKey);

  static Future<String?> readUserEmail() => _storage.read(key: _userEmailKey);

  static Future<void> clear() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _userEmailKey);
  }
}
