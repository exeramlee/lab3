import 'package:flutter_test/flutter_test.dart';
import 'package:lab6/core/errors/auth_failure.dart';
import 'package:lab6/core/models/app_user.dart';

void main() {
  group('AuthFailure.fromCode', () {
    test('hides whether the email or the password was wrong', () {
      for (final code in [
        'invalid-credential',
        'INVALID_LOGIN_CREDENTIALS',
        'wrong-password',
        'user-not-found',
      ]) {
        final failure = AuthFailure.fromCode(code);
        expect(failure.message, 'Неправильний email або пароль');
        expect(failure.field, isNull);
      }
    });

    test('points field errors at the right field', () {
      expect(
        AuthFailure.fromCode('email-already-in-use').field,
        AuthField.email,
      );
      expect(AuthFailure.fromCode('invalid-email').field, AuthField.email);
      expect(AuthFailure.fromCode('weak-password').field, AuthField.password);
    });

    test('marks expired sessions as requiring a recent login', () {
      expect(
        AuthFailure.fromCode('requires-recent-login').requiresRecentLogin,
        isTrue,
      );
      expect(
        AuthFailure.fromCode('user-token-expired').requiresRecentLogin,
        isTrue,
      );
    });

    test('never shows an unknown technical code to the user', () {
      final failure = AuthFailure.fromCode('internal-error-xyz');
      expect(failure.isUnknown, isTrue);
      expect(failure.message, isNot(contains('internal-error-xyz')));
    });
  });

  group('AppUser', () {
    test('splits the display name for the profile form', () {
      const user = AppUser(
        uid: '1',
        email: 'a@b.ua',
        displayName: 'Дмитро Антончик',
      );
      expect(user.firstName, 'Дмитро');
      expect(user.lastName, 'Антончик');
      expect(user.initials, 'ДА');
    });

    test('falls back to the email when there is no name', () {
      const user = AppUser(uid: '1', email: 'dima@b.ua');
      expect(user.fullName, 'dima@b.ua');
      expect(user.firstName, '');
      expect(user.initials, 'D');
    });
  });
}
