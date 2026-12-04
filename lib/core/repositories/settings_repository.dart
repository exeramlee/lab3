import 'package:shared_preferences/shared_preferences.dart';

/// Налаштування застосунку в SharedPreferences (прості пари ключ–значення):
/// нагадування, останній email для входу, сортування й фільтр списку покупок.
class SettingsRepository {
  static const String _remindersKey = 'reminders_enabled';
  static const String _lastEmailKey = 'last_email';
  static const String _sortKey = 'purchases_sort';
  static const String _filterKey = 'purchases_filter';

  final SharedPreferences _prefs;

  SettingsRepository(this._prefs);

  bool get remindersEnabled => _prefs.getBool(_remindersKey) ?? true;

  Future<void> setRemindersEnabled(bool value) =>
      _prefs.setBool(_remindersKey, value);

  String get lastEmail => _prefs.getString(_lastEmailKey) ?? '';

  Future<void> setLastEmail(String email) async {
    if (email.isEmpty) {
      await _prefs.remove(_lastEmailKey);
    } else {
      await _prefs.setString(_lastEmailKey, email);
    }
  }

  String? get purchasesSort => _prefs.getString(_sortKey);

  Future<void> setPurchasesSort(String value) =>
      _prefs.setString(_sortKey, value);

  String? get purchasesFilter => _prefs.getString(_filterKey);

  Future<void> setPurchasesFilter(String value) =>
      _prefs.setString(_filterKey, value);
}
