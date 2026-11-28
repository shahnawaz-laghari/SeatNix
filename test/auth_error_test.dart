import 'package:appwrite/appwrite.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seatnix/services/auth_service.dart';

AppwriteException _error(String type, String message, {int code = 400}) =>
    AppwriteException(message, code, type);

void main() {
  group('auth error messages', () {
    test('sign-in names the wrong password', () {
      expect(
        friendlyAuthMessage(
          _error('user_invalid_credentials', 'Invalid credentials'),
          flow: AuthFlow.signIn,
        ),
        'The password you entered is incorrect. Try again or reset it.',
      );
    });

    test('sign-in tells the user to create an account for unknown email', () {
      expect(
        friendlyAuthMessage(
          _error('user_not_found', 'User not found'),
          flow: AuthFlow.signIn,
        ),
        'No account exists for this email. Create one first.',
      );
    });

    test('registration names an existing email and a taken phone', () {
      expect(
        friendlyAuthMessage(
          _error('user_already_exists', 'User already exists'),
          flow: AuthFlow.signUp,
        ),
        'An account with this email already exists. Sign in instead.',
      );
      expect(
        friendlyAuthMessage(
          _error('user_already_exists', 'User with same phone already exists'),
          flow: AuthFlow.signUp,
        ),
        'This phone number is already registered. Use another number.',
      );
    });

    test('password rules and rate limits are explained precisely', () {
      expect(
        friendlyAuthMessage(
          _error('user_password_invalid', 'Password must contain a digit'),
          flow: AuthFlow.signUp,
        ),
        'Your password must include at least one number.',
      );
      expect(
        friendlyAuthMessage(
          _error('rate_limit_exceeded', 'Too many requests', code: 429),
          flow: AuthFlow.signIn,
        ),
        'Too many attempts. Wait a few minutes before trying again.',
      );
    });

    test('network failures are distinguished from bad credentials', () {
      expect(
        friendlyAuthMessage(
          _error('network', 'Failed host lookup'),
          flow: AuthFlow.signIn,
        ),
        'No internet connection. Check your connection and try again.',
      );
    });
  });
}
