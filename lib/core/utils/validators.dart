/// Локальна перевірка полів форм. Кожен метод повертає текст помилки
/// або null, якщо значення коректне, тому підходить для
/// `TextFormField.validator`.
abstract final class Validators {
  static const int minPasswordLength = 8;
  static const int maxWarrantyMonths = 600;

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _name = RegExp(r"^\p{L}[\p{L}'’ʼ-]*$", unicode: true);
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digit = RegExp(r'\d');
  static final RegExp _date = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$');
  static final RegExp _price = RegExp(r'^\d+([.,]\d{1,2})?$');
  static final RegExp _spaces = RegExp(r'\s+');

  static String? required(String? value, {required String message}) {
    return (value == null || value.trim().isEmpty) ? message : null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Введіть email';
    }
    return _email.hasMatch(email) ? null : 'Некоректний формат email';
  }

  /// Ім'я та прізвище одним полем (реєстрація).
  static String? fullName(String? value) {
    final parts = (value?.trim() ?? '').split(_spaces);
    if (parts.first.isEmpty) {
      return "Введіть ім'я та прізвище";
    }
    if (parts.length < 2) {
      return "Вкажіть і ім'я, і прізвище";
    }
    return parts.every(_name.hasMatch)
        ? null
        : "Ім'я може містити лише літери, апостроф і дефіс";
  }

  /// Окреме поле імені або прізвища (профіль).
  static String? namePart(String? value, {required String emptyMessage}) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return emptyMessage;
    }
    return _name.hasMatch(name)
        ? null
        : 'Лише літери, апостроф і дефіс, без пробілів';
  }

  /// Пароль під час входу: перевіряється лише заповнення, бо правильність
  /// пароля визначає Firebase Authentication.
  static String? loginPassword(String? value) {
    return (value == null || value.isEmpty) ? 'Введіть пароль' : null;
  }

  /// Новий пароль: щонайменше 8 символів, літери та цифри (ФВ-1).
  static String? newPassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Введіть пароль';
    }
    if (password.length < minPasswordLength) {
      return 'Щонайменше $minPasswordLength символів';
    }
    if (!_letter.hasMatch(password) || !_digit.hasMatch(password)) {
      return 'Пароль має містити літери та цифри';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Повторіть пароль';
    }
    return value == password ? null : 'Паролі не збігаються';
  }

  /// Дата у форматі ДД.ММ.РРРР, яка існує в календарі й не є майбутньою.
  static String? purchaseDate(String? value, {DateTime? now}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Введіть дату покупки';
    }
    final match = _date.firstMatch(text);
    if (match == null) {
      return 'Формат дати: ДД.ММ.РРРР';
    }
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return 'Такої дати не існує';
    }
    return date.isAfter(now ?? DateTime.now())
        ? 'Дата покупки не може бути в майбутньому'
        : null;
  }

  static String? price(String? value) {
    final text = (value ?? '').replaceAll(_spaces, '');
    if (text.isEmpty) {
      return 'Введіть ціну';
    }
    if (!_price.hasMatch(text)) {
      return 'Введіть число, наприклад 15499 або 15499,50';
    }
    final price = double.parse(text.replaceAll(',', '.'));
    return price > 0 ? null : 'Ціна має бути більшою за нуль';
  }

  static String? warrantyMonths(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Введіть строк гарантії';
    }
    final months = int.tryParse(text);
    if (months == null || months < 1 || months > maxWarrantyMonths) {
      return 'Ціле число від 1 до $maxWarrantyMonths';
    }
    return null;
  }
}
