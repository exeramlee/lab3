/// Поле форми, біля якого потрібно показати помилку.
enum AuthField { email, password, currentPassword }

/// Помилка автентифікації, зрозуміла користувачеві. Технічний текст винятку
/// Firebase в інтерфейс не потрапляє.
class AuthFailure implements Exception {
  static const String requiresRecentLoginCode = 'requires-recent-login';
  static const String unknownCode = 'unknown';

  final String code;
  final String message;
  final AuthField? field;

  const AuthFailure({required this.code, required this.message, this.field});

  /// Перетворює код помилки Firebase Authentication на повідомлення.
  factory AuthFailure.fromCode(String code) {
    switch (code) {
      case 'invalid-email':
        return AuthFailure(
          code: code,
          message: 'Некоректний формат email',
          field: AuthField.email,
        );
      case 'email-already-in-use':
        return AuthFailure(
          code: code,
          message: 'Цей email уже зареєстрований',
          field: AuthField.email,
        );
      case 'weak-password':
        return AuthFailure(
          code: code,
          message: 'Пароль занадто простий',
          field: AuthField.password,
        );
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
      case 'wrong-password':
      case 'user-not-found':
        return AuthFailure(code: code, message: 'Неправильний email або пароль');
      case 'user-disabled':
        return AuthFailure(code: code, message: 'Цей акаунт заблоковано');
      case 'too-many-requests':
        return AuthFailure(
          code: code,
          message: 'Забагато спроб. Спробуйте пізніше',
        );
      case 'network-request-failed':
        return AuthFailure(
          code: code,
          message: "Немає з'єднання з мережею. Перевірте інтернет",
        );
      case 'operation-not-allowed':
        return AuthFailure(
          code: code,
          message: 'Цей спосіб входу вимкнено. Зверніться до підтримки',
        );
      case requiresRecentLoginCode:
      case 'user-token-expired':
        return const AuthFailure(
          code: requiresRecentLoginCode,
          message: 'Сеанс застарів. Увійдіть в акаунт ще раз',
        );
      default:
        return const AuthFailure(
          code: unknownCode,
          message: 'Щось пішло не так. Спробуйте ще раз',
        );
    }
  }

  /// Під час зміни пароля неправильні дані означають саме поточний пароль.
  factory AuthFailure.wrongCurrentPassword() {
    return const AuthFailure(
      code: 'wrong-current-password',
      message: 'Поточний пароль неправильний',
      field: AuthField.currentPassword,
    );
  }

  bool get requiresRecentLogin => code == requiresRecentLoginCode;

  bool get isUnknown => code == unknownCode;

  @override
  String toString() => 'AuthFailure($code)';
}
