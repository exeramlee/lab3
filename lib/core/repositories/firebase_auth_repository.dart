import 'package:firebase_auth/firebase_auth.dart';

import '../errors/auth_failure.dart';
import '../models/app_user.dart';
import '../services/crash_reporter.dart';
import 'auth_repository.dart';

/// Реалізація [AuthRepository] на Firebase Authentication.
/// Єдине місце застосунку, яке звертається до [FirebaseAuth].
class FirebaseAuthRepository implements AuthRepository {
  static const Set<String> _badCredentialCodes = {
    'invalid-credential',
    'INVALID_LOGIN_CREDENTIALS',
    'wrong-password',
  };

  final FirebaseAuth _auth;
  final CrashReporter _crashReporter;

  FirebaseAuthRepository({required this._crashReporter, FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Stream<AppUser?> userChanges() => _auth.userChanges().map(_toAppUser);

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _saveNameAfterSignUp(credential.user, fullName);
    });
  }

  @override
  Future<void> signIn({required String email, required String password}) {
    return _guard(() async {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    });
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _guard(() => _auth.sendPasswordResetEmail(email: email));
  }

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  Future<void> updateDisplayName({required String fullName}) {
    return _guard(() => _requireUser().updateDisplayName(fullName));
  }

  @override
  Future<void> updatePhotoUrl({required String? photoUrl}) {
    return _guard(() => _requireUser().updatePhotoURL(photoUrl));
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _guard(() async {
      final user = _requireUser();
      await _reauthenticate(user, currentPassword);
      await user.updatePassword(newPassword);
    });
  }

  Future<void> _reauthenticate(User user, String password) async {
    final email = user.email;
    if (email == null) {
      throw AuthFailure.fromCode(AuthFailure.requiresRecentLoginCode);
    }
    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );
    try {
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      if (_badCredentialCodes.contains(error.code)) {
        throw AuthFailure.wrongCurrentPassword();
      }
      rethrow;
    }
  }

  /// Акаунт на цей момент уже створено, тому збій збереження імені не є
  /// невдалою реєстрацією: ім'я можна вказати пізніше в профілі.
  Future<void> _saveNameAfterSignUp(User? user, String fullName) async {
    try {
      await user?.updateDisplayName(fullName);
    } on FirebaseAuthException catch (error, stackTrace) {
      await _crashReporter.recordNonFatal(
        error,
        stackTrace,
        reason: "Не вдалося зберегти ім'я після реєстрації",
      );
    }
  }

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw AuthFailure.fromCode(AuthFailure.requiresRecentLoginCode);
    }
    return user;
  }

  /// Перетворює винятки Firebase на [AuthFailure]. Несподівані помилки
  /// реєструються в Crashlytics як нефатальні.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error, stackTrace) {
      final failure = AuthFailure.fromCode(error.code);
      if (failure.isUnknown) {
        await _reportUnexpected(error, stackTrace, 'Код: ${error.code}');
      }
      throw failure;
    } on Exception catch (error, stackTrace) {
      await _reportUnexpected(error, stackTrace, 'Невідомий виняток');
      throw AuthFailure.fromCode(AuthFailure.unknownCode);
    }
  }

  Future<void> _reportUnexpected(
    Object error,
    StackTrace stackTrace,
    String details,
  ) {
    return _crashReporter.recordNonFatal(
      error,
      stackTrace,
      reason: 'Помилка автентифікації. $details',
    );
  }

  AppUser? _toAppUser(User? user) {
    if (user == null) {
      return null;
    }
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }
}
