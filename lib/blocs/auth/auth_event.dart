part of 'auth_bloc.dart';

/// Події автентифікації.
sealed class AuthEvent {
  const AuthEvent();
}

/// Почати стежити за сеансом (відновлення сеансу, вхід, вихід).
class AuthStarted extends AuthEvent {
  const AuthStarted();
}

class SignInSubmitted extends AuthEvent {
  final String email;
  final String password;

  const SignInSubmitted({required this.email, required this.password});
}

class SignUpSubmitted extends AuthEvent {
  final String fullName;
  final String email;
  final String password;

  const SignUpSubmitted({
    required this.fullName,
    required this.email,
    required this.password,
  });
}

class PasswordResetSubmitted extends AuthEvent {
  final String email;

  const PasswordResetSubmitted(this.email);
}

class SignOutRequested extends AuthEvent {
  const SignOutRequested();
}
