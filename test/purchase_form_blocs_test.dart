import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab6/blocs/create_purchase/create_purchase_bloc.dart';
import 'package:lab6/blocs/update_purchase/update_purchase_bloc.dart';
import 'package:lab6/core/models/purchase.dart';
import 'package:lab6/core/repositories/in_memory_repositories.dart';

Purchase _purchase(String id, {String? receiptPath}) => Purchase(
  id: id,
  name: 'Товар $id',
  store: 'Магазин',
  purchasedAt: DateTime(2026, 3, 14),
  amount: 1000,
  warrantyMonths: 12,
  receiptUrl: receiptPath == null ? null : 'https://storage.test/$receiptPath',
  receiptPath: receiptPath,
);

final _photo = File('receipt.jpg');

void main() {
  group('CreatePurchaseBloc', () {
    late InMemoryPurchaseRepository purchases;
    late InMemoryStorageRepository storage;
    late CreatePurchaseBloc bloc;

    setUp(() {
      purchases = InMemoryPurchaseRepository();
      storage = InMemoryStorageRepository();
      bloc = CreatePurchaseBloc(
        purchases: purchases,
        storage: storage,
        userId: 'u1',
      );
    });

    tearDown(() => bloc.close());

    test('без фото: creating -> success, фото не завантажується', () async {
      final states = <CreatePurchaseState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(CreatePurchaseSubmitted(_purchase('a')));
      await bloc.stream.firstWhere((s) => s is PurchaseCreateSuccessState);
      await sub.cancel();

      expect(states.first, isA<PurchaseCreatingState>());
      expect(storage.uploaded, isEmpty);
      expect((await purchases.loadAll()).single.id, 'a');
    });

    // + Фото потрапляє в покупку.
    test('з фото: файл завантажується, посилання потрапляє в покупку', () async {
      bloc.add(CreatePurchaseSubmitted(_purchase('a'), receipt: _photo));
      final done = await bloc.stream.firstWhere(
        (s) => s is PurchaseCreateSuccessState,
      );

      final saved = (done as PurchaseCreateSuccessState).purchase;
      expect(storage.uploaded, hasLength(1));
      expect(saved.receiptPath, storage.uploaded.single);
      expect(saved.receiptUrl, contains(storage.uploaded.single));
      expect((await purchases.loadAll()).single.receiptPath, saved.receiptPath);
    });

    // + Збій бази видаляє завантажене фото.
    test('збій бази видаляє щойно завантажене фото', () async {
      purchases.writeFailure = StateError('permission-denied');

      bloc.add(CreatePurchaseSubmitted(_purchase('a'), receipt: _photo));
      final result = await bloc.stream.firstWhere(
        (s) => s is PurchaseCreateErrorState,
      );

      expect((result as PurchaseCreateErrorState).message, isNotEmpty);
      expect(storage.deleted, storage.uploaded);
      expect(await purchases.loadAll(), isEmpty);
    });

    test('збій завантаження фото не створює покупку', () async {
      storage.uploadFailure = StateError('network');

      bloc.add(CreatePurchaseSubmitted(_purchase('a'), receipt: _photo));
      await bloc.stream.firstWhere((s) => s is PurchaseCreateErrorState);

      expect(await purchases.loadAll(), isEmpty);
    });
  });

  group('UpdatePurchaseBloc', () {
    late InMemoryPurchaseRepository purchases;
    late InMemoryStorageRepository storage;
    late UpdatePurchaseBloc bloc;
    final existing = _purchase('a', receiptPath: 'users/u1/receipts/old.jpg');

    setUp(() {
      purchases = InMemoryPurchaseRepository(seed: [existing]);
      storage = InMemoryStorageRepository();
      bloc = UpdatePurchaseBloc(
        purchases: purchases,
        storage: storage,
        userId: 'u1',
      );
    });

    tearDown(() => bloc.close());

    test('зміна полів лишає фото чека без змін', () async {
      bloc.add(UpdatePurchaseSubmitted(existing.copyWith(name: 'Нова назва')));
      await bloc.stream.firstWhere((s) => s is PurchaseUpdateSuccessState);

      final saved = (await purchases.loadAll()).single;
      expect(saved.name, 'Нова назва');
      expect(saved.receiptPath, 'users/u1/receipts/old.jpg');
      expect(storage.uploaded, isEmpty);
      expect(storage.deleted, isEmpty);
    });

    // + Нове фото замінює старе.
    test('нове фото замінює старе, старий файл видаляється', () async {
      bloc.add(UpdatePurchaseSubmitted(existing, newReceipt: _photo));
      await bloc.stream.firstWhere((s) => s is PurchaseUpdateSuccessState);

      final saved = (await purchases.loadAll()).single;
      expect(saved.receiptPath, storage.uploaded.single);
      expect(storage.deleted, ['users/u1/receipts/old.jpg']);
    });

    test('видалення фото очищає посилання і файл у сховищі', () async {
      bloc.add(UpdatePurchaseSubmitted(existing, removeReceipt: true));
      await bloc.stream.firstWhere((s) => s is PurchaseUpdateSuccessState);

      final saved = (await purchases.loadAll()).single;
      expect(saved.receiptUrl, isNull);
      expect(saved.receiptPath, isNull);
      expect(storage.deleted, ['users/u1/receipts/old.jpg']);
    });

    // + Збій бази лишає старе фото.
    test('збій бази лишає старе фото і прибирає нове', () async {
      purchases.writeFailure = StateError('offline');

      bloc.add(UpdatePurchaseSubmitted(existing, newReceipt: _photo));
      await bloc.stream.firstWhere((s) => s is PurchaseUpdateErrorState);

      expect(storage.deleted, storage.uploaded);
      expect(storage.deleted, isNot(contains('users/u1/receipts/old.jpg')));
      expect(
        (await purchases.loadAll()).single.receiptPath,
        'users/u1/receipts/old.jpg',
      );
    });
  });
}
