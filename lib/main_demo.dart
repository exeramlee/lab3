import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/errors/auth_failure.dart';
import 'core/models/app_user.dart';
import 'core/data/mock_data.dart';
import 'core/repositories/auth_repository.dart';
import 'core/repositories/in_memory_repositories.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crash_reporter.dart';

/// Демо-запуск без Firebase (flutter run -t lib/main_demo.dart): користувачі
/// й покупки живуть у пам'яті (початкові дані – MockData), а налаштування
/// зберігаються в SharedPreferences. Firestore і Storage не використовуються.
/// Потрібен для перевірки інтерфейсу на емуляторі без реального акаунта.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final stores = <String, InMemoryPurchaseRepository>{};
  runApp(
    WarrantyApp(
      authRepository: _DemoAuthRepository(),
      analytics: _DemoAnalytics(),
      crashReporter: _DemoCrashReporter(),
      preferences: preferences,
      purchaseRepositoryFactory: (userId) => stores.putIfAbsent(
        userId,
        () => InMemoryPurchaseRepository(seed: MockData.purchases()),
      ),
      storageRepository: InMemoryStorageRepository(),
      userProfileRepository: InMemoryUserProfileRepository(),
    ),
  );
}

class _DemoAuthRepository implements AuthRepository {
  final _controller = StreamController<AppUser?>.broadcast();
  final Map<String, String> _passwords = {'demo@example.com': 'Demo12345'};
  final Map<String, String> _names = {'demo@example.com': 'Дмитро Антончик'};
  AppUser? _user;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> userChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  void _emit(AppUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (_passwords[email] != password) {
      throw AuthFailure.fromCode('invalid-credential');
    }
    _emit(AppUser(uid: email, email: email, displayName: _names[email]));
  }

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (_passwords.containsKey(email)) {
      throw AuthFailure.fromCode('email-already-in-use');
    }
    _passwords[email] = password;
    _names[email] = fullName;
    _emit(AppUser(uid: email, email: email, displayName: fullName));
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
  }

  @override
  Future<void> signOut() async => _emit(null);

  @override
  Future<void> updateDisplayName({required String fullName}) async {
    final user = _user!;
    _names[user.email] = fullName;
    _emit(
      AppUser(
        uid: user.uid,
        email: user.email,
        displayName: fullName,
        photoUrl: user.photoUrl,
      ),
    );
  }

  @override
  Future<void> updatePhotoUrl({required String? photoUrl}) async {
    final user = _user!;
    _emit(
      AppUser(
        uid: user.uid,
        email: user.email,
        displayName: user.displayName,
        photoUrl: photoUrl,
      ),
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _user!;
    if (_passwords[user.email] != currentPassword) {
      throw AuthFailure.wrongCurrentPassword();
    }
    _passwords[user.email] = newPassword;
  }
}

class _DemoAnalytics implements AnalyticsService {
  @override
  List<NavigatorObserver> get navigatorObservers => const [];

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {}

  @override
  Future<void> logLogin() async {}

  @override
  Future<void> logScreen(String screenName) async {}

  @override
  Future<void> logSignUp() async {}

  @override
  Future<void> setUserId(String? userId) async {}
}

class _DemoCrashReporter implements CrashReporter {
  @override
  void crash() {}

  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stackTrace, {
    required String reason,
  }) async {}

  @override
  Future<void> setUserId(String? userId) async {}
}
