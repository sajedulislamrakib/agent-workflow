import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_config.dart';
import '../data/auth_token_store.dart';

/// Authentication state for the Supabase Auth gate.
///
/// States:
///  - [AuthStatus.unknown]     : not resolved yet (probing backend health).
///  - [AuthStatus.open]        : backend gate OFF (local Mac dev) — no login
///                               needed, app works exactly as before.
///  - [AuthStatus.signedOut]   : gate ON (or forced) and no valid session.
///  - [AuthStatus.signedIn]    : valid Supabase session present.
enum AuthStatus { unknown, open, signedOut, signedIn }

class AuthState {
  const AuthState({
    required this.status,
    this.email,
    this.errorMessage,
  });

  const AuthState.unknown()
      : status = AuthStatus.unknown,
        email = null,
        errorMessage = null;
  const AuthState.open()
      : status = AuthStatus.open,
        email = null,
        errorMessage = null;
  const AuthState.signedOut({this.errorMessage})
      : status = AuthStatus.signedOut,
        email = null;
  const AuthState.signedIn({this.email})
      : status = AuthStatus.signedIn,
        errorMessage = null;

  final AuthStatus status;
  final String? email;
  final String? errorMessage;

  bool get isSignedIn => status == AuthStatus.signedIn;
  bool get blocksApp => status == AuthStatus.signedOut;
}

/// Dio interceptor that attaches `Authorization: Bearer <token>` when a
/// session exists. No-op without a token, so local open mode is unchanged.
///
/// MUST stay synchronous: the secure-storage mirror is loaded once into
/// [_cachedToken] (refreshed on sign-in/out via [syncTokenCache]) and
/// requests never await platform channels. Awaiting inside `onRequest`
/// breaks fake-async widget tests and can stall the 3s health poll.
class AuthHeaderInterceptor extends Interceptor {
  static String? _cachedToken;

  static void syncTokenCache(String? token) {
    _cachedToken = (token == null || token.isEmpty) ? null : token;
  }

  static String? get cachedToken => _cachedToken;

  SupabaseClient? get _client =>
      AuthConfig.isConfigured && Supabase.instance.isInitialized
          ? Supabase.instance.client
          : null;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _client?.auth.currentSession?.accessToken ?? _cachedToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}

/// Global auth controller. Call [resolveInitialState] once at startup
/// (after Supabase.initialize) to decide open vs login-gated mode.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Widget tests pump WafaArchitectApp without running main()'s probe.
    // In that case the gate must resolve immediately (open) instead of
    // spinning forever on `unknown`. Real runs call resolveInitialState()
    // from main() before first frame settles; FORCE_LOGIN still blocks.
    if (!AuthConfig.isConfigured && !AuthConfig.forceLoginInDebug) {
      return const AuthState.open();
    }
    return const AuthState.unknown();
  }

  static String friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('Invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (text.contains('Email not confirmed')) {
      return 'Please confirm your email first (check your inbox).';
    }
    if (text.contains('User already registered')) {
      return 'Account already exists. Try signing in instead.';
    }
    if (text.contains('Password should be')) {
      return 'Password must be at least 6 characters.';
    }
    if (text.contains('Failed host lookup') ||
        text.contains('SocketException') ||
        text.contains('Connection refused')) {
      return 'Cannot reach the login server. Check your connection.';
    }
    return 'Login failed. Please try again.';
  }

  /// Decide the initial gate state from the backend health probe result.
  /// [authGateEnabled] mirrors backend `dependencies.authGateEnabled`.
  Future<void> resolveInitialState({required bool authGateEnabled}) async {
    final needsLogin = authGateEnabled || AuthConfig.forceLoginInDebug;
    if (!needsLogin) {
      state = const AuthState.open();
      return;
    }
    if (!AuthConfig.isConfigured) {
      state = const AuthState.signedOut(
        errorMessage:
            'Login is required by the server, but this app build has no '
            'Supabase keys. Rebuild with --dart-define=SUPABASE_URL and '
            '--dart-define=SUPABASE_ANON_KEY.',
      );
      return;
    }

    final client = Supabase.instance.client;
    final session = client.auth.currentSession;
    if (session != null) {
      final email = session.user.email;
      await AuthTokenStore.saveSession(
        accessToken: session.accessToken,
        email: email,
      );
      AuthHeaderInterceptor.syncTokenCache(session.accessToken);
      state = AuthState.signedIn(email: email);
      return;
    }
    // Restart path: Supabase session gone but secure-storage mirror remains.
    final saved = await AuthTokenStore.readAccessToken();
    if (saved != null && saved.isNotEmpty) {
      AuthHeaderInterceptor.syncTokenCache(saved);
      state = AuthState.signedIn(email: await AuthTokenStore.readUserEmail());
      return;
    }
    state = const AuthState.signedOut();
  }

  Future<bool> signIn({required String email, required String password}) async {
    if (!AuthConfig.isConfigured) {
      state = const AuthState.signedOut(
        errorMessage: 'Supabase is not configured in this build.',
      );
      return false;
    }
    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final session = res.session;
      final user = res.user;
      if (session == null || user == null) {
        state = const AuthState.signedOut(
          errorMessage: 'Login failed. Please try again.',
        );
        return false;
      }
      await AuthTokenStore.saveSession(
        accessToken: session.accessToken,
        email: user.email,
      );
      AuthHeaderInterceptor.syncTokenCache(session.accessToken);
      state = AuthState.signedIn(email: user.email);
      return true;
    } on AuthException catch (e) {
      state = AuthState.signedOut(errorMessage: friendlyError(e));
      return false;
    } catch (e) {
      state = AuthState.signedOut(errorMessage: friendlyError(e));
      return false;
    }
  }

  Future<bool> signUp({required String email, required String password}) async {
    if (!AuthConfig.isConfigured) {
      state = const AuthState.signedOut(
        errorMessage: 'Supabase is not configured in this build.',
      );
      return false;
    }
    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      if (res.session != null && res.user != null) {
        await AuthTokenStore.saveSession(
          accessToken: res.session!.accessToken,
          email: res.user!.email,
        );
        AuthHeaderInterceptor.syncTokenCache(res.session!.accessToken);
        state = AuthState.signedIn(email: res.user!.email);
        return true;
      }
      // Email confirmation pending (depends on Supabase project settings).
      state = const AuthState.signedOut(
        errorMessage: 'Account created. Check your inbox to confirm, then sign in.',
      );
      return false;
    } on AuthException catch (e) {
      state = AuthState.signedOut(errorMessage: friendlyError(e));
      return false;
    } catch (e) {
      state = AuthState.signedOut(errorMessage: friendlyError(e));
      return false;
    }
  }

  Future<void> signOut() async {
    if (AuthConfig.isConfigured && Supabase.instance.isInitialized) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {
        // Local cleanup below still runs.
      }
    }
    await AuthTokenStore.clear();
    AuthHeaderInterceptor.syncTokenCache(null);
    state = const AuthState.signedOut();
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Shared interceptor instance (created lazily; safe before init check).
final authHeaderInterceptorProvider = Provider<AuthHeaderInterceptor>(
  (_) => AuthHeaderInterceptor(),
);
