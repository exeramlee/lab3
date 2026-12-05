import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:lab6/core/errors/auth_failure.dart';
import 'package:lab6/core/models/app_user.dart';
import 'package:lab6/core/repositories/auth_repository.dart';
import 'package:lab6/core/services/analytics_service.dart';
import 'package:lab6/core/services/crash_reporter.dart';

/// Репозиторій у пам'яті: тести керують результатом кожної операції
/// через [failure] і можуть затримати відповідь через [pending].
class FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<AppUser?>.broadcast();

  AppUser? _user;

  /// Якщо задано, наступні операції завершуються цією помилкою.
  AuthFailure? failure;

  /// Якщо задано, операції чекають на завершення цього Completer.
  Completer<void>? pending;

  int signInCalls = 0;
  String? lastResetEmail;
  String? lastPhotoUrl;

  FakeAuthRepository({this._user});

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> userChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  Future<void> _run(void Function() onSuccess) async {
    await pending?.future;
    final error = failure;
    if (error != null) {
      throw error;
    }
    onSuccess();
  }

  void _emit(AppUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _run(
      () => _emit(AppUser(uid: 'new', email: email, displayName: fullName)),
    );
  }

  @override
  Future<void> signIn({required String email, required String password}) {
    signInCalls++;
    return _run(
      () => _emit(
        AppUser(uid: 'uid', email: email, displayName: 'Дмитро Антончик'),
      ),
    );
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _run(() => lastResetEmail = email);
  }

  @override
  Future<void> signOut() => _run(() => _emit(null));

  @override
  Future<void> updateDisplayName({required String fullName}) {
    return _run(() {
      final user = _user!;
      _emit(AppUser(uid: user.uid, email: user.email, displayName: fullName));
    });
  }

  @override
  Future<void> updatePhotoUrl({required String? photoUrl}) {
    return _run(() => lastPhotoUrl = photoUrl);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _run(() {});
  }
}

class FakeAnalytics implements AnalyticsService {
  final List<String> events = [];

  @override
  List<NavigatorObserver> get navigatorObservers => const [];

  @override
  Future<void> logLogin() async => events.add('login');

  @override
  Future<void> logSignUp() async => events.add('sign_up');

  @override
  Future<void> logScreen(String screenName) async {}

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    events.add(name);
  }

  @override
  Future<void> setUserId(String? userId) async {}
}

class FakeCrashReporter implements CrashReporter {
  final List<String> reasons = [];

  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stackTrace, {
    required String reason,
  }) async {
    reasons.add(reason);
  }

  @override
  Future<void> setUserId(String? userId) async {}

  @override
  void crash() {}
}
