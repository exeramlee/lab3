import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Реєстрація помилок у сервісі моніторингу стабільності.
abstract interface class CrashReporter {
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stackTrace, {
    required String reason,
  });

  Future<void> setUserId(String? userId);

  /// Аварійно завершує застосунок, щоб перевірити фатальні звіти.
  void crash();
}

/// Реалізація [CrashReporter] на Firebase Crashlytics.
class FirebaseCrashReporter implements CrashReporter {
  final FirebaseCrashlytics _crashlytics;

  FirebaseCrashReporter({FirebaseCrashlytics? crashlytics})
      : _crashlytics = crashlytics ?? FirebaseCrashlytics.instance;

  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stackTrace, {
    required String reason,
  }) {
    return _crashlytics.recordError(
      error,
      stackTrace,
      reason: reason,
      fatal: false,
    );
  }

  @override
  Future<void> setUserId(String? userId) {
    return _crashlytics.setUserIdentifier(userId ?? '');
  }

  @override
  void crash() => _crashlytics.crash();
}
