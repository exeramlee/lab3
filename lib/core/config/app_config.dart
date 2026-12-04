import 'package:flutter/foundation.dart';

/// Конфігурація середовища (ЛР № 7). Значення передаються під час запуску чи збирання:
///   flutter run --flavor dev --dart-define-from-file=config/dev.json
/// Без параметрів діють значення за замовчуванням (production), тому тести й
/// звичайний `flutter run` працюють без додаткових налаштувань.
/// Це не секрети: усе, що потрапляє в клієнтську збірку, можна витягнути з неї.
abstract final class AppConfig {
  /// Назва середовища: development або production.
  static const String env = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'production',
  );

  /// Назва застосунку, яку показує сам застосунок (на пристрої її задає flavor).
  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Гарантія',
  );

  /// Розширене логування в консоль.
  static const bool enableLogging = bool.fromEnvironment('ENABLE_LOGGING');

  static bool get isDevelopment => env == 'development';

  /// Підпис для банера й екрана профілю: DEV або PROD.
  static String get label => isDevelopment ? 'DEV' : 'PROD';

  /// Лог, що вмикається лише коли ENABLE_LOGGING=true.
  static void log(String message) {
    if (enableLogging) debugPrint('[$label] $message');
  }
}
