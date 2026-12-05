import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';

/// Назви власних подій Firebase Analytics.
abstract final class AnalyticsEvents {
  static const String loginFailed = 'login_failed';
  static const String passwordResetRequested = 'password_reset_requested';
  static const String profileUpdated = 'profile_updated';
  static const String avatarChanged = 'avatar_changed';
  static const String passwordChanged = 'password_changed';
  static const String purchaseSaved = 'purchase_saved';
}

/// Реєстрація дій користувача та переходів між екранами.
abstract interface class AnalyticsService {
  List<NavigatorObserver> get navigatorObservers;

  Future<void> logLogin();

  Future<void> logSignUp();

  Future<void> logScreen(String screenName);

  Future<void> logEvent(String name, {Map<String, Object>? parameters});

  Future<void> setUserId(String? userId);
}

/// Реалізація [AnalyticsService] на Firebase Analytics.
class FirebaseAnalyticsService implements AnalyticsService {
  static const String _emailMethod = 'email';

  final FirebaseAnalytics _analytics;

  FirebaseAnalyticsService({FirebaseAnalytics? analytics})
      : _analytics = analytics ?? FirebaseAnalytics.instance;

  @override
  List<NavigatorObserver> get navigatorObservers => [
        FirebaseAnalyticsObserver(analytics: _analytics),
      ];

  @override
  Future<void> logLogin() => _analytics.logLogin(loginMethod: _emailMethod);

  @override
  Future<void> logSignUp() => _analytics.logSignUp(signUpMethod: _emailMethod);

  @override
  Future<void> logScreen(String screenName) {
    return _analytics.logScreenView(screenName: screenName);
  }

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) {
    return _analytics.logEvent(name: name, parameters: parameters);
  }

  @override
  Future<void> setUserId(String? userId) => _analytics.setUserId(id: userId);
}
