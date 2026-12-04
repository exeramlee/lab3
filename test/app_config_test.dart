import 'package:flutter_test/flutter_test.dart';
import 'package:lab6/core/config/app_config.dart';

void main() {
  // Тести запускаються без --dart-define, тож діє конфігурація за замовчуванням.
  test('за замовчуванням застосунок працює в production без логування', () {
    expect(AppConfig.env, 'production');
    expect(AppConfig.isDevelopment, isFalse);
    expect(AppConfig.label, 'PROD');
    expect(AppConfig.appName, 'Гарантія');
    expect(AppConfig.enableLogging, isFalse);
  });
}
