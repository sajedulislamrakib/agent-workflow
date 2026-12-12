import 'dart:async';
import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

/// macOS Google OAuth2 sign-in via loopback redirect (R-INT-01):
/// binds a one-shot `HttpServer` on the exact loopback port declared at
/// `oauth/start` time, opens the auth URL in the default browser, and
/// completes when Google redirects with `?code=…&state=…`.
///
/// The authorization code is handed to the caller (the controller), which
/// exchanges it through the backend `/callback` endpoint — the PKCE
/// verifier never leaves the backend.
class GoogleOAuthService {
  GoogleOAuthService({Future<bool> Function(Uri)? launchFn})
    : _launch = launchFn ?? launchUrl;

  final Future<bool> Function(Uri) _launch;

  /// Picks a free loopback port for the redirect URI. The server is bound
  /// again inside [signIn] on the same port (tiny race window, acceptable
  /// for a desktop loopback flow).
  Future<String> allocateRedirectUri() async {
    final probe = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = probe.port;
    await probe.close(force: true);
    return 'http://127.0.0.1:$port/callback';
  }

  /// Runs the browser sign-in against [redirectUri] (must be the exact URI
  /// passed to `oauth/start`). Returns the authorization code.
  /// Throws [GoogleOAuthException] on cancel/timeout/state mismatch.
  Future<String> signIn({
    required String authUrl,
    required String expectedState,
    required String redirectUri,
  }) async {
    final port = Uri.parse(redirectUri).port;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);

    final completer = Completer<String>();
    // Attach immediately: the loopback handler can complete (or error)
    // before `await completer.future` below subscribes — an unlistened
    // error would escape as an unhandled async exception (zone crash).
    completer.future.ignore();
    final subscription = server.listen((request) {
      final uri = request.uri;
      final code = uri.queryParameters['code'];
      final state = uri.queryParameters['state'];
      final error = uri.queryParameters['error'];
      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.html
        ..write(
          '<html><body style="font-family:sans-serif;text-align:center;'
          'padding-top:60px"><h2>Google connected</h2>'
          '<p>You can close this tab and return to Wafa Architect AI.</p>'
          '</body></html>',
        );
      unawaited(request.response.close());
      if (error != null && error.isNotEmpty) {
        if (!completer.isCompleted) {
          completer.completeError(
            GoogleOAuthException('Google sign-in failed: $error'),
          );
        }
        return;
      }
      if (state != expectedState) {
        if (!completer.isCompleted) {
          completer.completeError(
            const GoogleOAuthException(
              'OAuth state mismatch — sign-in aborted',
            ),
          );
        }
        return;
      }
      if (code == null || code.isEmpty) {
        if (!completer.isCompleted) {
          completer.completeError(
            const GoogleOAuthException(
              'No authorization code returned by Google',
            ),
          );
        }
        return;
      }
      if (!completer.isCompleted) completer.complete(code);
    });

    try {
      final launched = await _launch(Uri.parse(authUrl));
      if (!launched) {
        throw const GoogleOAuthException(
          'Could not open the browser for Google sign-in',
        );
      }
      return await completer.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () => throw const GoogleOAuthException(
          'Google sign-in timed out — try again',
        ),
      );
    } finally {
      await subscription.cancel();
      await server.close(force: true);
    }
  }
}

/// Sign-in failure surfaced to the user (never logged with secrets).
class GoogleOAuthException implements Exception {
  const GoogleOAuthException(this.message);
  final String message;
  @override
  String toString() => message;
}
