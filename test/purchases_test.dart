import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab6/app.dart';
import 'package:lab6/blocs/purchases/purchases_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:lab6/core/data/mock_data.dart';
import 'package:lab6/core/models/app_user.dart';
import 'package:lab6/core/models/purchase.dart';
import 'package:lab6/core/repositories/firestore_purchase_repository.dart';
import 'package:lab6/core/repositories/in_memory_repositories.dart';
import 'package:lab6/core/repositories/settings_repository.dart';
import 'package:lab6/core/utils/formatters.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

Purchase _purchase(String id, {int months = 12, int daysLeft = 100}) {
  final today = Formatters.dateOnly(DateTime.now());
  final end = DateTime(today.year, today.month, today.day + daysLeft);
  return Purchase(
    id: id,
    name: 'Товар $id',
    store: 'Магазин',
    purchasedAt: Formatters.addMonths(end, -months),
    amount: 1000,
    warrantyMonths: months,
  );
}

/// Блок із репозиторієм у пам'яті, наповненим MockData (5 покупок).
Future<(PurchasesBloc, InMemoryPurchaseRepository, InMemoryStorageRepository)>
_createBloc({List<Purchase>? seed}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final repository = InMemoryPurchaseRepository(
    seed: seed ?? MockData.purchases(),
  );
  final storage = InMemoryStorageRepository();
  final bloc = PurchasesBloc(
    repository: repository,
    storage: storage,
    settings: SettingsRepository(prefs),
  );
  return (bloc, repository, storage);
}

void main() {
  group('Formatters', () {
    test('додає місяці без переходу в наступний місяць', () {
      expect(
        Formatters.addMonths(DateTime(2026, 1, 31), 1),
        DateTime(2026, 2, 28),
      );
      expect(
        Formatters.addMonths(DateTime(2026, 3, 14), 24),
        DateTime(2028, 3, 14),
      );
    });

    test('форматує та розбирає дату й ціну', () {
      expect(Formatters.date(DateTime(2026, 3, 5)), '05.03.2026');
      expect(Formatters.parseDate('14.03.2026'), DateTime(2026, 3, 14));
      expect(Formatters.parseDate('31.02.2026'), isNull);
      expect(Formatters.price(28999), '28 999 ₴');
      expect(Formatters.price(1499.5), '1 499,50 ₴');
      expect(Formatters.parsePrice('15 499,50'), 15499.5);
    });
  });

  group('Підпис гарантій на головній', () {
    test('узгоджує слова з числом', () {
      expect(
        Formatters.expiringSummary(1),
        '1 гарантія скоро закінчується',
      );
      expect(
        Formatters.expiringSummary(21),
        '21 гарантія скоро закінчується',
      );
      expect(Formatters.expiringSummary(2), '2 гарантії скоро закінчуються');
      expect(Formatters.expiringSummary(0), '0 гарантій скоро закінчуються');
      expect(Formatters.expiringSummary(5), '5 гарантій скоро закінчуються');
      expect(Formatters.expiringSummary(11), '11 гарантій скоро закінчуються');
      expect(Formatters.expiringSummary(12), '12 гарантій скоро закінчуються');
    });
  });

  group('Purchase', () {
    test('статус гарантії залежить від кількості днів до кінця', () {
      expect(_purchase('a', daysLeft: 200).status, WarrantyStatus.active);
      expect(_purchase('b', daysLeft: 10).status, WarrantyStatus.expiring);
      expect(_purchase('c', daysLeft: -1).status, WarrantyStatus.expired);
    });

    test('серіалізується в JSON і назад', () {
      final purchase = _purchase('a');
      final restored = Purchase.fromJson(purchase.toJson());
      expect(restored.name, purchase.name);
      expect(restored.purchasedAt, purchase.purchasedAt);
      expect(restored.amount, purchase.amount);
    });
  });

  group('FirestorePurchaseRepository', () {
    late FakeFirebaseFirestore firestore;
    late FirestorePurchaseRepository repository;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repository = FirestorePurchaseRepository(firestore, userId: 'u1');
    });

    test('записує покупку в users/{uid}/purchases і читає її назад', () async {
      final purchase = _purchase('a').copyWith(
        receiptUrl: 'https://x/a.jpg',
        receiptPath: 'users/u1/receipts/a.jpg',
      );
      await repository.add(purchase);

      final doc = await firestore.doc('users/u1/purchases/a').get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['userId'], 'u1');
      expect(doc.data()!['purchasedAt'], isA<Timestamp>());
      expect(doc.data()!['warrantyEndsAt'], isA<Timestamp>());

      final items = await repository.loadAll();
      expect(items, hasLength(1));
      expect(items.single.name, purchase.name);
      expect(items.single.purchasedAt, purchase.purchasedAt);
      expect(items.single.receiptUrl, 'https://x/a.jpg');
    });

    test('оновлює та видаляє покупку', () async {
      final purchase = _purchase('a');
      await repository.add(purchase);
      await repository.update(purchase.copyWith(name: 'Нова назва'));
      expect((await repository.loadAll()).single.name, 'Нова назва');

      await repository.delete('a');
      expect(await repository.loadAll(), isEmpty);
    });

    test('потік віддає список одразу і після кожної зміни', () async {
      final emitted = <int>[];
      final subscription = repository.watchAll().listen(
        (items) => emitted.add(items.length),
      );
      await Future<void>.delayed(Duration.zero);
      await repository.add(_purchase('a'));
      await repository.add(_purchase('b'));
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      expect(emitted.first, 0);
      expect(emitted.last, 2);
    });

    test('покупки різних користувачів не змішуються', () async {
      await repository.add(_purchase('mine'));
      final other = FirestorePurchaseRepository(firestore, userId: 'u2');
      expect(await other.loadAll(), isEmpty);
    });
  });

  group('PurchasesBloc', () {
    test('завантажує список: loading -> loaded', () async {
      final (bloc, _, _) = await _createBloc();
      addTearDown(bloc.close);

      final states = <PurchasesStatus>[];
      final subscription = bloc.stream.listen((s) => states.add(s.status));
      bloc.add(const PurchasesStarted());
      await bloc.stream.firstWhere((s) => s.status == PurchasesStatus.loaded);
      await subscription.cancel();

      expect(states, [PurchasesStatus.loading, PurchasesStatus.loaded]);
      expect(bloc.state.items, hasLength(5));
    });

    test('список оновлюється сам, коли репозиторій змінюється', () async {
      final (bloc, repository, _) = await _createBloc();
      addTearDown(bloc.close);
      bloc.add(const PurchasesStarted());
      await bloc.stream.firstWhere((s) => s.status == PurchasesStatus.loaded);

      // Створення й редагування виконують інші BLoC; цей лише отримує потік.
      await repository.add(_purchase('x'));
      await bloc.stream.firstWhere((s) => s.items.length == 6);
      expect(bloc.state.byId('x'), isNotNull);

      await repository.update(_purchase('x').copyWith(name: 'Нова назва'));
      await bloc.stream.firstWhere((s) => s.byId('x')?.name == 'Нова назва');
    });

    test('видалення прибирає покупку разом із фото чека', () async {
      final withReceipt = _purchase('r').copyWith(
        receiptUrl: 'https://x/r.jpg',
        receiptPath: 'users/u1/receipts/r.jpg',
      );
      final (bloc, repository, storage) = await _createBloc(
        seed: [withReceipt, _purchase('plain')],
      );
      addTearDown(bloc.close);
      bloc.add(const PurchasesStarted());
      await bloc.stream.firstWhere((s) => s.items.length == 2);

      bloc.add(const PurchaseDeleted('r'));
      await bloc.stream.firstWhere((s) => s.items.length == 1);
      expect(storage.deleted, ['users/u1/receipts/r.jpg']);

      bloc.add(const PurchaseDeleted('plain'));
      await bloc.stream.firstWhere((s) => s.items.isEmpty);
      // Фото немає, тому сховище вдруге не чіпали.
      expect(storage.deleted, hasLength(1));
      expect(await repository.loadAll(), isEmpty);
    });

    test('помилка видалення не змінює список і повідомляє про збій', () async {
      final (bloc, repository, _) = await _createBloc();
      addTearDown(bloc.close);
      bloc.add(const PurchasesStarted());
      await bloc.stream.firstWhere((s) => s.status == PurchasesStatus.loaded);

      repository.writeFailure = StateError('permission-denied');
      bloc.add(const PurchaseDeleted('seed-1'));
      final failed = await bloc.stream.firstWhere((s) => s.error != null);
      expect(failed.error, 'Не вдалося видалити покупку');
      expect(bloc.state.items, hasLength(5));
    });

    test('пошук, фільтр і сортування працюють над списком', () async {
      final (bloc, _, _) = await _createBloc();
      addTearDown(bloc.close);
      bloc.add(const PurchasesStarted());
      await bloc.stream.firstWhere((s) => s.status == PurchasesStatus.loaded);

      bloc.add(const PurchasesQueryChanged('lg'));
      await bloc.stream.firstWhere((s) => s.query == 'lg');
      expect(bloc.state.visible.map((p) => p.store), ['Eldorado']);

      bloc.add(const PurchasesQueryChanged(''));
      bloc.add(const PurchasesFilterChanged(PurchaseFilter.expired));
      await bloc.stream.firstWhere((s) => s.filter == PurchaseFilter.expired);
      expect(
        bloc.state.visible.every((p) => p.status == WarrantyStatus.expired),
        isTrue,
      );

      bloc.add(const PurchasesFilterChanged(PurchaseFilter.all));
      bloc.add(const PurchasesSortChanged(PurchaseSort.priceDesc));
      await bloc.stream.firstWhere((s) => s.sort == PurchaseSort.priceDesc);
      final prices = bloc.state.visible.map((p) => p.amount).toList();
      expect(prices, [...prices]..sort((a, b) => b.compareTo(a)));
    });

    test('запам\'ятовує фільтр і сортування у SharedPreferences', () async {
      final (bloc, repository, storage) = await _createBloc();
      bloc.add(const PurchasesFilterChanged(PurchaseFilter.expiring));
      bloc.add(const PurchasesSortChanged(PurchaseSort.name));
      await bloc.stream.firstWhere((s) => s.sort == PurchaseSort.name);
      await bloc.close();

      final prefs = await SharedPreferences.getInstance();
      final restored = PurchasesBloc(
        repository: repository,
        storage: storage,
        settings: SettingsRepository(prefs),
      );
      addTearDown(restored.close);
      restored.add(const PurchasesStarted());
      await restored.stream.firstWhere(
        (s) => s.status == PurchasesStatus.loaded,
      );
      expect(restored.state.filter, PurchaseFilter.expiring);
      expect(restored.state.sort, PurchaseSort.name);
    });
  });

  group('Екрани покупок', () {
    const user = AppUser(
      uid: 'uid',
      email: 'dmytro@example.com',
      displayName: 'Дмитро Антончик',
    );

    Future<void> pumpApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        WarrantyApp(
          authRepository: FakeAuthRepository(user: user),
          analytics: FakeAnalytics(),
          crashReporter: FakeCrashReporter(),
          preferences: preferences,
          purchaseRepositoryFactory: (_) =>
              InMemoryPurchaseRepository(seed: MockData.purchases()),
          storageRepository: InMemoryStorageRepository(),
          userProfileRepository: InMemoryUserProfileRepository(),
        ),
      );
      await tester.pumpAndSettle();
      // Чекаємо, поки зникне SnackBar «Сеанс відновлено», що закриває кнопку.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }

    testWidgets('список показує початкові дані та пошук їх фільтрує', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Покупки'));
      await tester.pumpAndSettle();

      expect(find.text('Смартфон Samsung Galaxy S24'), findsOneWidget);
      expect(find.text('Телевізор LG OLED C4'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Sony');
      await tester.pumpAndSettle();
      expect(find.text('Навушники Sony WH-1000XM5'), findsOneWidget);
      expect(find.text('Телевізор LG OLED C4'), findsNothing);
    });

    testWidgets('нова покупка з\'являється у списку', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Покупки'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      Finder field(String label) => find.widgetWithText(TextFormField, label);
      await tester.enterText(field('Назва товару'), 'Пилосос Dyson');
      await tester.enterText(field('Магазин'), 'Rozetka');
      await tester.enterText(field('Дата покупки'), '01.10.2026');
      await tester.enterText(field('Ціна, ₴'), '15499');
      await tester.enterText(field('Гарантія, місяців'), '24');
      await tester.tap(find.widgetWithText(FilledButton, 'Зберегти'));
      await tester.pumpAndSettle();

      expect(find.text('Покупку додано'), findsOneWidget);
      expect(find.text('Пилосос Dyson'), findsOneWidget);
    });

    testWidgets('видалення прибирає покупку зі списку', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Покупки'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Телевізор LG OLED C4'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Видалити'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Видалити'));
      await tester.pumpAndSettle();

      expect(find.text('Телевізор LG OLED C4'), findsNothing);
      expect(find.text('Покупку видалено'), findsOneWidget);
    });
  });
}
