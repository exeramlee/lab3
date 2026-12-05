import '../models/purchase.dart';
import '../utils/formatters.dart';

/// Hardcoded-покупки для першого запуску. Дати рахуються від поточного дня,
/// тому в списку завжди є гарантії всіх трьох станів: діє, спливає, сплила.
abstract final class MockData {
  static List<Purchase> purchases({DateTime? now}) {
    final today = Formatters.dateOnly(now ?? DateTime.now());

    // [назва, магазин, гарантія (міс.), днів до кінця гарантії, ціна, нотатки]
    final rows = <(String, String, int, int, double, String)>[
      ('Смартфон Samsung Galaxy S24', 'Comfy', 24, 520, 28999, 'Талон у коробці'),
      ('Телевізор LG OLED C4', 'Eldorado', 36, 910, 41299, ''),
      ('Ноутбук Lenovo IdeaPad 5', 'Rozetka', 12, 32, 32499, ''),
      ('Навушники Sony WH-1000XM5', 'Allo', 12, -150, 10999, ''),
      ('Пральна машина Bosch Serie 4', 'Фокстрот', 24, 19, 19799, ''),
    ];

    return [
      for (final (index, row) in rows.indexed)
        Purchase(
          id: 'seed-${index + 1}',
          name: row.$1,
          store: row.$2,
          // Дата покупки = (кінець гарантії) мінус строк гарантії.
          purchasedAt: Formatters.addMonths(
            DateTime(today.year, today.month, today.day + row.$4),
            -row.$3,
          ),
          amount: row.$5,
          warrantyMonths: row.$3,
          notes: row.$6,
        ),
    ];
  }
}
