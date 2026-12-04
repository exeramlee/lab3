import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab6/app.dart';
import 'package:lab6/core/errors/auth_failure.dart';
import 'package:lab6/core/models/app_user.dart';
import 'package:lab6/core/repositories/in_memory_repositories.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

const _user = AppUser(
  uid: 'uid',
  email: 'dmytro@example.com',
  displayName: 'Дмитро Антончик',
);

Future<FakeAuthRepository> _pumpApp(
  WidgetTester tester, {
  AppUser? user,
  FakeAnalytics? analytics,
}) async {
  // Висота з запасом, щоб усі поля й кнопки форм були на екрані.
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final repository = FakeAuthRepository(user: user);
  await tester.pumpWidget(
    WarrantyApp(
      authRepository: repository,
      analytics: analytics ?? FakeAnalytics(),
      crashReporter: FakeCrashReporter(),
      preferences: preferences,
      purchaseRepositoryFactory: (_) => InMemoryPurchaseRepository(),
      storageRepository: InMemoryStorageRepository(),
      userProfileRepository: InMemoryUserProfileRepository(),
    ),
  );
  await tester.pump();
  return repository;
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(FilledButton, label));
  await tester.pump();
}

Future<void> _fillLogin(WidgetTester tester) async {
  await tester.enterText(_field('Email'), 'dmytro@example.com');
  await tester.enterText(_field('Пароль'), 'Secret1234');
}

Future<void> _openProfile(WidgetTester tester) async {
  await tester.tap(find.text('Профіль'));
  await tester.pumpAndSettle();
}

void main() {
  group('Сеанс', () {
    testWidgets('без сеансу показує порожній екран входу', (tester) async {
      await _pumpApp(tester);

      expect(find.widgetWithText(FilledButton, 'Увійти'), findsOneWidget);
      expect(
        tester.widget<TextFormField>(_field('Email')).controller?.text,
        isEmpty,
      );
    });

    testWidgets('відновлює сеанс і показує повідомлення', (tester) async {
      await _pumpApp(tester, user: _user);
      await tester.pump();

      expect(find.text('Привіт, Дмитро'), findsOneWidget);
      expect(find.text('Сеанс відновлено: Дмитро Антончик'), findsOneWidget);
    });

    testWidgets('вихід повертає на екран входу', (tester) async {
      await _pumpApp(tester, user: _user);
      await _openProfile(tester);

      await tester.ensureVisible(find.text('Вийти з акаунта'));
      await tester.tap(find.text('Вийти з акаунта'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilledButton, 'Увійти'), findsOneWidget);
      expect(find.text('Ви вийшли з акаунта'), findsOneWidget);
    });
  });

  group('Вхід', () {
    testWidgets('порожня форма не надсилає запит', (tester) async {
      final repository = await _pumpApp(tester);

      await _tapButton(tester, 'Увійти');

      expect(find.text('Введіть email'), findsOneWidget);
      expect(find.text('Введіть пароль'), findsOneWidget);
      expect(repository.signInCalls, 0);
    });

    testWidgets('успішний вхід відкриває головний екран', (tester) async {
      final analytics = FakeAnalytics();
      await _pumpApp(tester, analytics: analytics);
      await _fillLogin(tester);

      await _tapButton(tester, 'Увійти');
      await tester.pumpAndSettle();

      expect(find.text('Привіт, Дмитро'), findsOneWidget);
      expect(find.text('Вхід виконано'), findsOneWidget);
      expect(analytics.events, contains('login'));
    });

    testWidgets('неправильні дані показують зрозуміле повідомлення', (
      tester,
    ) async {
      final repository = await _pumpApp(tester);
      repository.failure = AuthFailure.fromCode('invalid-credential');
      await _fillLogin(tester);

      await _tapButton(tester, 'Увійти');
      await tester.pumpAndSettle();

      expect(find.text('Неправильний email або пароль'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Увійти'), findsOneWidget);
    });

    testWidgets('під час запиту кнопка заблокована', (tester) async {
      final repository = await _pumpApp(tester);
      repository.pending = Completer<void>();
      await _fillLogin(tester);

      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.pump();
      expect(repository.signInCalls, 1);

      repository.pending!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('Реєстрація', () {
    Future<void> openRegister(WidgetTester tester) async {
      await tester.tap(find.text('Створити акаунт'));
      await tester.pumpAndSettle();
    }

    Future<void> fillForm(WidgetTester tester) async {
      await tester.enterText(_field("Ім'я та прізвище"), 'Дмитро Антончик');
      await tester.enterText(_field('Email'), 'dmytro@example.com');
      await tester.enterText(_field('Пароль'), 'Secret1234');
      await tester.enterText(_field('Повторіть пароль'), 'Secret1234');
    }

    testWidgets('перевіряє всі поля форми', (tester) async {
      await _pumpApp(tester);
      await openRegister(tester);
      await tester.enterText(_field('Email'), 'wrong');
      await tester.enterText(_field('Пароль'), 'short');
      await tester.enterText(_field('Повторіть пароль'), 'other');

      await _tapButton(tester, 'Зареєструватися');

      expect(find.text("Введіть ім'я та прізвище"), findsOneWidget);
      expect(find.text('Некоректний формат email'), findsOneWidget);
      expect(find.text('Щонайменше 8 символів'), findsOneWidget);
      expect(find.text('Паролі не збігаються'), findsOneWidget);
    });

    testWidgets('зайнятий email показує помилку біля поля й зникає '
        'після виправлення', (tester) async {
      final repository = await _pumpApp(tester);
      await openRegister(tester);
      await fillForm(tester);
      repository.failure = AuthFailure.fromCode('email-already-in-use');

      await _tapButton(tester, 'Зареєструватися');
      await tester.pumpAndSettle();
      expect(find.text('Цей email уже зареєстрований'), findsOneWidget);

      await tester.enterText(_field('Email'), 'new@example.com');
      await tester.pumpAndSettle();
      expect(find.text('Цей email уже зареєстрований'), findsNothing);
    });

    testWidgets('успішна реєстрація відкриває головний екран', (tester) async {
      final analytics = FakeAnalytics();
      await _pumpApp(tester, analytics: analytics);
      await openRegister(tester);
      await fillForm(tester);

      await _tapButton(tester, 'Зареєструватися');
      await tester.pumpAndSettle();

      expect(find.text('Привіт, Дмитро'), findsOneWidget);
      expect(find.text('Акаунт створено'), findsOneWidget);
      expect(analytics.events, contains('sign_up'));
    });
  });

  testWidgets('відновлення пароля передає введений email', (tester) async {
    final repository = await _pumpApp(tester);
    await tester.enterText(_field('Email'), 'dmytro@example.com');
    await tester.tap(find.text('Забули пароль?'));
    await tester.pumpAndSettle();

    await _tapButton(tester, 'Надіслати посилання');
    await tester.pumpAndSettle();

    expect(repository.lastResetEmail, 'dmytro@example.com');
    expect(find.widgetWithText(FilledButton, 'Увійти'), findsOneWidget);
  });

  group('Профіль', () {
    testWidgets('зміна імені оновлює екран і привітання', (tester) async {
      await _pumpApp(tester, user: _user);
      await _openProfile(tester);

      await tester.enterText(_field("Ім'я"), 'Олег');
      await tester.ensureVisible(find.text('Зберегти зміни'));
      await _tapButton(tester, 'Зберегти зміни');
      await tester.pumpAndSettle();

      expect(find.text('Олег Антончик'), findsOneWidget);
      expect(find.text('Зміни збережено'), findsOneWidget);

      await tester.tap(find.text('Головна'));
      await tester.pumpAndSettle();
      expect(find.text('Привіт, Олег'), findsOneWidget);
    });

    testWidgets('порожнє ім\'я не зберігається', (tester) async {
      await _pumpApp(tester, user: _user);
      await _openProfile(tester);

      await tester.enterText(_field("Ім'я"), '');
      await tester.ensureVisible(find.text('Зберегти зміни'));
      await _tapButton(tester, 'Зберегти зміни');

      expect(find.text("Введіть ім'я"), findsOneWidget);
    });

    testWidgets('вибір готового фото зберігає посилання', (tester) async {
      final repository = await _pumpApp(tester, user: _user);
      await _openProfile(tester);

      await tester.tap(find.byIcon(Icons.photo_camera));
      await tester.pumpAndSettle();
      expect(find.text('Фото профілю'), findsOneWidget);

      await tester.tap(find.byType(InkWell).last);
      await tester.pumpAndSettle();

      expect(repository.lastPhotoUrl, startsWith('https://'));
      expect(find.text('Фото профілю оновлено'), findsOneWidget);
    });
  });

  group('Зміна пароля', () {
    Future<void> openAndFill(WidgetTester tester) async {
      await _openProfile(tester);
      await tester.tap(find.text('Змінити пароль'));
      await tester.pumpAndSettle();
      await tester.enterText(_field('Поточний пароль'), 'Secret1234');
      await tester.enterText(_field('Новий пароль'), 'NewSecret2026');
      await tester.enterText(_field('Повторіть новий пароль'), 'NewSecret2026');
    }

    testWidgets('неправильний поточний пароль показується біля поля', (
      tester,
    ) async {
      final repository = await _pumpApp(tester, user: _user);
      await openAndFill(tester);
      repository.failure = AuthFailure.wrongCurrentPassword();

      await _tapButton(tester, 'Змінити пароль');
      await tester.pumpAndSettle();

      expect(find.text('Поточний пароль неправильний'), findsOneWidget);
    });

    testWidgets('новий пароль не може збігатися з поточним', (tester) async {
      await _pumpApp(tester, user: _user);
      await openAndFill(tester);
      await tester.enterText(_field('Новий пароль'), 'Secret1234');
      await tester.enterText(_field('Повторіть новий пароль'), 'Secret1234');

      await _tapButton(tester, 'Змінити пароль');

      expect(
        find.text('Новий пароль має відрізнятися від поточного'),
        findsOneWidget,
      );
    });

    testWidgets('requires-recent-login пропонує повторний вхід', (
      tester,
    ) async {
      final repository = await _pumpApp(tester, user: _user);
      await openAndFill(tester);
      repository.failure = AuthFailure.fromCode('requires-recent-login');

      await _tapButton(tester, 'Змінити пароль');
      await tester.pumpAndSettle();
      expect(find.text('Потрібен повторний вхід'), findsOneWidget);

      repository.failure = null;
      await tester.tap(find.text('Увійти знову'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilledButton, 'Увійти'), findsOneWidget);
      expect(repository.currentUser, isNull);
    });

    testWidgets('успішна зміна закриває екран', (tester) async {
      await _pumpApp(tester, user: _user);
      await openAndFill(tester);

      await _tapButton(tester, 'Змінити пароль');
      await tester.pumpAndSettle();

      expect(find.text('Пароль змінено'), findsOneWidget);
      expect(find.text('Зміна пароля'), findsNothing);
    });
  });

  testWidgets('форма покупки не зберігає некоректні дані', (tester) async {
    await _pumpApp(tester, user: _user);
    await tester.tap(find.text('Додати покупку'));
    await tester.pumpAndSettle();
    // SnackBar про відновлення сеансу перекриває кнопку внизу екрана.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await _tapButton(tester, 'Зберегти');

    expect(find.text('Введіть назву товару'), findsOneWidget);
    expect(find.text('Введіть дату покупки'), findsOneWidget);
    expect(find.text('Нова покупка'), findsOneWidget);
  });
}
