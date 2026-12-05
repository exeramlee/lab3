import 'package:flutter_test/flutter_test.dart';
import 'package:lab6/core/models/purchase.dart';
import 'package:lab6/core/services/reminder_service.dart';

Purchase _p(DateTime bought, int months) => Purchase(
  id: '1',
  name: 'Товар',
  store: 'Магазин',
  purchasedAt: bought,
  amount: 100,
  warrantyMonths: months,
);

void main() {
  test('нагадування настає за 30 днів до кінця гарантії о 9:00', () {
    final at = LocalReminderService.reminderTime(
      _p(DateTime(2026, 1, 15), 12),
      now: DateTime(2026, 2, 1),
    );
    // Гарантія до 15.01.2027, мінус 30 днів = 16.12.2026.
    expect(at, DateTime(2026, 12, 16, 9));
  });

  test('минуле нагадування не планується', () {
    final at = LocalReminderService.reminderTime(
      _p(DateTime(2026, 1, 15), 1),
      now: DateTime(2026, 6, 1),
    );
    expect(at, isNull);
  });
}
