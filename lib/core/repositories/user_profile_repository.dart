import '../models/app_user.dart';

/// Профіль користувача в базі даних (колекція `users`). Облікові дані й
/// пароль зберігає Firebase Authentication, а тут лежать дані для застосунку.
abstract interface class UserProfileRepository {
  /// Створює документ профілю, якщо його ще немає, інакше нічого не змінює
  /// (окрім дати останнього входу).
  Future<void> ensureProfile(AppUser user);

  /// Оновлює ім'я й прізвище.
  Future<void> updateName({required String uid, required String fullName});

  /// Записує посилання на фото профілю (або null, щоб прибрати).
  Future<void> updatePhoto({required String uid, required String? photoUrl});
}
