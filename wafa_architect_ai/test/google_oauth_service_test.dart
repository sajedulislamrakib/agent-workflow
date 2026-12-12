import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/features/productivity/data/google_oauth_service.dart';

/// Loopback OAuth sign-in: allocating a redirect URI, launching (faked),
/// and a real HTTP GET to the one-shot server completes with the code.
/// State mismatch and launch failure surface as [GoogleOAuthException].
void main() {
  test('signIn completes via loopback redirect with matching state', () async {
    final service = GoogleOAuthService(
      launchFn: (uri) async {
        // Simulate Google redirecting back to the loopback server.
        final redirect = Uri.parse(
          '${uri.queryParameters['redirect_uri']}?code=test-code-123&state=test-state',
        );
        final client = HttpClient();
        try {
          final request = await client.getUrl(redirect);
          final response = await request.close();
          await response.drain<void>();
        } finally {
          client.close(force: true);
        }
        return true;
      },
    );

    final redirectUri = await service.allocateRedirectUri();
    final authUrl =
        'https://accounts.google.com/o/oauth2/v2/auth?redirect_uri=${Uri.encodeQueryComponent(redirectUri)}';

    final code = await service.signIn(
      authUrl: authUrl,
      expectedState: 'test-state',
      redirectUri: redirectUri,
    );
    expect(code, 'test-code-123');
  });

  test('signIn aborts on state mismatch', () async {
    final service = GoogleOAuthService(
      launchFn: (uri) async {
        final redirect = Uri.parse(
          '${uri.queryParameters['redirect_uri']}?code=x&state=WRONG',
        );
        final client = HttpClient();
        try {
          final request = await client.getUrl(redirect);
          final response = await request.close();
          await response.drain<void>();
        } finally {
          client.close(force: true);
        }
        return true;
      },
    );

    final redirectUri = await service.allocateRedirectUri();
    final authUrl =
        'https://accounts.google.com/o/oauth2/v2/auth?redirect_uri=${Uri.encodeQueryComponent(redirectUri)}';

    await expectLater(
      service.signIn(
        authUrl: authUrl,
        expectedState: 'expected-state',
        redirectUri: redirectUri,
      ),
      throwsA(isA<GoogleOAuthException>()),
    );
  });

  test('signIn fails cleanly when the browser cannot open', () async {
    final service = GoogleOAuthService(launchFn: (_) async => false);
    final redirectUri = await service.allocateRedirectUri();

    await expectLater(
      service.signIn(
        authUrl: 'https://example.com/auth',
        expectedState: 's',
        redirectUri: redirectUri,
      ),
      throwsA(isA<GoogleOAuthException>()),
    );
  });
}
