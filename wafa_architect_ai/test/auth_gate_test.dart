import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/features/auth/application/auth_controller.dart';

void main() {
  group('AuthState', () {
    test('unknown/open neither block nor sign in', () {
      expect(const AuthState.unknown().blocksApp, isFalse);
      expect(const AuthState.open().blocksApp, isFalse);
      expect(const AuthState.open().isSignedIn, isFalse);
    });

    test('signedOut blocks the app', () {
      const s = AuthState.signedOut(errorMessage: 'nope');
      expect(s.blocksApp, isTrue);
      expect(s.errorMessage, 'nope');
    });

    test('signedIn carries email', () {
      const s = AuthState.signedIn(email: 'a@b.com');
      expect(s.isSignedIn, isTrue);
      expect(s.blocksApp, isFalse);
      expect(s.email, 'a@b.com');
    });
  });

  group('AuthController.friendlyError', () {
    test('maps known Supabase messages to plain English', () {
      expect(
        AuthController.friendlyError(
          Exception('Invalid login credentials'),
        ),
        'Incorrect email or password.',
      );
      expect(
        AuthController.friendlyError(
          Exception('User already registered'),
        ),
        'Account already exists. Try signing in instead.',
      );
    });
  });
}
