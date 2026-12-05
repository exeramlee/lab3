import 'package:flutter_test/flutter_test.dart';
import 'package:lab6/core/utils/validators.dart';

void main() {
  group('email', () {
    test('accepts a valid address and surrounding spaces', () {
      expect(Validators.email('user@example.com'), isNull);
      expect(Validators.email('  user@example.com '), isNull);
    });

    test('rejects empty and malformed addresses', () {
      expect(Validators.email(''), 'Введіть email');
      expect(Validators.email(null), 'Введіть email');
      for (final value in ['user', 'user@', '@a.com', 'a@b', 'a b@c.com']) {
        expect(Validators.email(value), 'Некоректний формат email');
      }
    });
  });

  group('fullName', () {
    test('accepts Ukrainian names with apostrophe and hyphen', () {
      expect(Validators.fullName('Дмитро Антончик'), isNull);
      expect(Validators.fullName("Мар'яна Іваненко-Коваль"), isNull);
      expect(Validators.fullName('Олег  Ткач'), isNull);
    });

    test('requires both parts and letters only', () {
      expect(Validators.fullName(''), "Введіть ім'я та прізвище");
      expect(Validators.fullName('   '), "Введіть ім'я та прізвище");
      expect(Validators.fullName('Дмитро'), "Вкажіть і ім'я, і прізвище");
      expect(Validators.fullName('Дмитро 123'), isNotNull);
    });
  });

  group('newPassword', () {
    test('requires 8 characters, letters and digits', () {
      expect(Validators.newPassword('Secret12'), isNull);
      expect(Validators.newPassword('Пароль123'), isNull);
      expect(Validators.newPassword(''), 'Введіть пароль');
      expect(Validators.newPassword('Abc1234'), 'Щонайменше 8 символів');
      expect(Validators.newPassword('12345678'), isNotNull);
      expect(Validators.newPassword('abcdefgh'), isNotNull);
    });
  });

  test('confirmPassword compares with the original password', () {
    expect(Validators.confirmPassword('Secret12', 'Secret12'), isNull);
    expect(Validators.confirmPassword('', 'Secret12'), 'Повторіть пароль');
    expect(
      Validators.confirmPassword('Secret13', 'Secret12'),
      'Паролі не збігаються',
    );
  });

  group('purchaseDate', () {
    final now = DateTime(2026, 11, 6);

    test('accepts past dates and today', () {
      expect(Validators.purchaseDate('01.10.2026', now: now), isNull);
      expect(Validators.purchaseDate('06.11.2026', now: now), isNull);
      expect(Validators.purchaseDate('29.02.2024', now: now), isNull);
    });

    test('rejects bad format, impossible and future dates', () {
      expect(Validators.purchaseDate('', now: now), isNotNull);
      expect(
        Validators.purchaseDate('2026-10-01', now: now),
        'Формат дати: ДД.ММ.РРРР',
      );
      expect(
        Validators.purchaseDate('31.02.2026', now: now),
        'Такої дати не існує',
      );
      expect(
        Validators.purchaseDate('07.11.2026', now: now),
        'Дата покупки не може бути в майбутньому',
      );
    });
  });

  test('price accepts formatted numbers and rejects the rest', () {
    expect(Validators.price('15 499'), isNull);
    expect(Validators.price('15499,50'), isNull);
    expect(Validators.price('0.5'), isNull);
    expect(Validators.price(''), 'Введіть ціну');
    expect(Validators.price('abc'), isNotNull);
    expect(Validators.price('0'), 'Ціна має бути більшою за нуль');
    expect(Validators.price('-5'), isNotNull);
  });

  test('warrantyMonths accepts whole numbers in range', () {
    expect(Validators.warrantyMonths('24'), isNull);
    expect(Validators.warrantyMonths(''), isNotNull);
    expect(Validators.warrantyMonths('0'), isNotNull);
    expect(Validators.warrantyMonths('601'), isNotNull);
    expect(Validators.warrantyMonths('1.5'), isNotNull);
  });
}
