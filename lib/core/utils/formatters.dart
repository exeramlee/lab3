/// Перетворення дат і чисел між форматом форм (ДД.ММ.РРРР, «15 499,50»)
/// та значеннями моделі.
abstract final class Formatters {
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Додає місяці й не виходить за межі короткого місяця
  /// (31.01 + 1 міс. = 28.02, а не 03.03).
  static DateTime addMonths(DateTime date, int months) {
    final target = DateTime(date.year, date.month + months, 1);
    final lastDay = DateTime(target.year, target.month + 1, 0).day;
    return DateTime(
      target.year,
      target.month,
      date.day > lastDay ? lastDay : date.day,
    );
  }

  static String date(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day.$month.${value.year}';
  }

  /// Розбирає ДД.ММ.РРРР; для некоректного рядка повертає null.
  static DateTime? parseDate(String text) {
    final match = RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{4})$').firstMatch(
      text.trim(),
    );
    if (match == null) {
      return null;
    }
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    final date = DateTime(year, month, day);
    final isReal = date.year == year && date.month == month && date.day == day;
    return isReal ? date : null;
  }

  /// 28999 -> «28 999 ₴», 1499.5 -> «1 499,50 ₴».
  static String price(double amount) {
    final hasFraction = amount != amount.truncateToDouble();
    final fixed = amount.toStringAsFixed(hasFraction ? 2 : 0);
    final parts = fixed.split('.');
    final integer = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ' ',
    );
    return '${hasFraction ? '$integer,${parts[1]}' : integer} ₴';
  }

  /// Розбирає ціну з поля форми («15 499,50», «15499.5»).
  static double? parsePrice(String text) {
    final cleaned = text
        .replaceAll(RegExp(r'[\s ]'), '')
        .replaceAll('₴', '')
        .replaceAll(',', '.');
    return double.tryParse(cleaned);
  }

  /// Підпис картки на головній з узгодженням числа:
  /// 1 гарантія, 2–4 гарантії, 5 і більше гарантій (11–14 – теж «гарантій»).
  static String expiringSummary(int count) {
    final lastDigit = count % 10;
    final isTeen = count % 100 >= 11 && count % 100 <= 14;
    if (lastDigit == 1 && !isTeen) {
      return '$count гарантія скоро закінчується';
    }
    final isFew = lastDigit >= 2 && lastDigit <= 4 && !isTeen;
    return '$count ${isFew ? 'гарантії' : 'гарантій'} скоро закінчуються';
  }

  /// Залишок гарантії для підпису в списку.
  static String remaining(int daysLeft) {
    if (daysLeft < 0) {
      return '—';
    }
    if (daysLeft >= 60) {
      return '${(daysLeft / 30).floor()} міс.';
    }
    return '$daysLeft дн.';
  }
}
