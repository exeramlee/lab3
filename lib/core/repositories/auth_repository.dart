import '../models/app_user.dart';

/// Контракт автентифікації та керування профілем. Екрани залежать від цього
/// інтерфейсу, а не від Firebase. Усі методи у разі помилки кидають
/// AuthFailure із повідомленням для користувача.
abstract interface class AuthRepository {
  /// Поточний користувач або null, якщо вхід не виконано.
  AppUser? get currentUser;

  /// Стан сеансу: вхід, вихід, відновлення сеансу та зміни профілю.
  Stream<AppUser?> userChanges();

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> signOut();

  Future<void> updateDisplayName({required String fullName});

  /// Зберігає посилання на фото; null прибирає фото профілю.
  Future<void> updatePhotoUrl({required String? photoUrl});

  /// Підтверджує поточний пароль і встановлює новий.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
