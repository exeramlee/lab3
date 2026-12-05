import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/purchase.dart';

/// Локальні нагадування про кінець гарантії (ФВ-11): за 30 днів до дати
/// завершення гарантії показується сповіщення з назвою товару.
abstract interface class ReminderService {
  /// Ідентифікатори покупок, на сповіщення яких натиснув користувач.
  Stream<String> get taps;

  /// Приводить заплановані сповіщення у відповідність до списку покупок:
  /// якщо нагадування вимкнено – скасовує всі.
  Future<void> sync({required bool enabled, required List<Purchase> purchases});
}

/// Реалізація без сповіщень: для тестів і демонстраційного запуску.
class NoopReminderService implements ReminderService {
  const NoopReminderService();

  @override
  Stream<String> get taps => const Stream.empty();

  @override
  Future<void> sync({
    required bool enabled,
    required List<Purchase> purchases,
  }) async {}
}

/// Сповіщення через flutter_local_notifications. Час спрацювання – 9:00 за
/// місцевим часом у день, що на [leadDays] днів раніше за кінець гарантії.
/// Режим «неточний» не потребує дозволу на точні будильники.
class LocalReminderService implements ReminderService {
  static const int leadDays = 30;
  static const int _reminderHour = 9;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _taps = StreamController.broadcast();
  Future<void>? _initialization;

  @override
  Stream<String> get taps => _taps.stream;

  Future<void> _ensureInitialized() {
    return _initialization ??= () async {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null) {
            _taps.add(payload);
          }
        },
      );
    }();
  }

  /// Момент нагадування для покупки; null, якщо він уже минув.
  static DateTime? reminderTime(Purchase purchase, {DateTime? now}) {
    final end = purchase.warrantyEndsAt;
    final at = DateTime(
      end.year,
      end.month,
      end.day - leadDays,
      _reminderHour,
    );
    return at.isAfter(now ?? DateTime.now()) ? at : null;
  }

  /// Синхронізації виконуються по черзі: дві одночасні скасовували б
  /// сповіщення одна одної, а запит дозволу не можна повторити, поки він
  /// відкритий.
  Future<void> _queue = Future.value();

  @override
  Future<void> sync({
    required bool enabled,
    required List<Purchase> purchases,
  }) {
    final next = _queue.then((_) => _sync(enabled, purchases));
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _sync(bool enabled, List<Purchase> purchases) async {
    await _ensureInitialized();
    await _plugin.cancelAllPendingNotifications();
    if (!enabled) {
      return;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (await android?.areNotificationsEnabled() == false) {
      await android?.requestNotificationsPermission();
    }


    for (final purchase in purchases) {
      final at = reminderTime(purchase);
      if (at == null) {
        continue;
      }
      await _plugin.zonedSchedule(
        id: purchase.id.hashCode & 0x7fffffff,
        title: 'Гарантія спливає через $leadDays днів',
        body: '${purchase.name}: діє до ${purchase.warrantyUntil}',
        // TZDateTime.from переводить момент часу, тому достатньо UTC.
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'warranty_reminders',
            'Нагадування про гарантію',
            channelDescription: 'Сповіщення за 30 днів до кінця гарантії',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: purchase.id,
      );
    }
  }
}
