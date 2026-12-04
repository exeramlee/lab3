import 'dart:async';
import 'dart:io';

import '../models/app_user.dart';
import '../models/purchase.dart';
import 'purchase_repository.dart';
import 'storage_repository.dart';
import 'user_profile_repository.dart';

/// Репозиторії у пам'яті для демо-запуску без Firebase (main_demo.dart) і
/// тестів. Поведінка та сама, що й у Firestore-реалізації: потік одразу
/// віддає поточний список і повторює його після кожної зміни.
class InMemoryPurchaseRepository implements PurchaseRepository {
  final _controller = StreamController<List<Purchase>>.broadcast();
  List<Purchase> _items;

  /// Якщо задано, наступні операції запису завершуються цією помилкою.
  Object? writeFailure;

  InMemoryPurchaseRepository({List<Purchase> seed = const []})
    : _items = [...seed];

  void _publish() => _controller.add(List.unmodifiable(_items));

  void _checkWrite() {
    final error = writeFailure;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<List<Purchase>> loadAll() async => List.unmodifiable(_items);

  @override
  Stream<List<Purchase>> watchAll() async* {
    yield List.unmodifiable(_items);
    yield* _controller.stream;
  }

  @override
  Future<void> add(Purchase purchase) async {
    _checkWrite();
    _items = [purchase, ..._items];
    _publish();
  }

  @override
  Future<void> update(Purchase purchase) async {
    _checkWrite();
    _items = [
      for (final item in _items) item.id == purchase.id ? purchase : item,
    ];
    _publish();
  }

  @override
  Future<void> delete(String id) async {
    _checkWrite();
    _items = [
      for (final item in _items)
        if (item.id != id) item,
    ];
    _publish();
  }
}

/// «Сховище файлів» у пам'яті: нічого не завантажує, лише запам'ятовує
/// шляхи, щоб тести могли перевірити, які файли додали й видалили.
class InMemoryStorageRepository implements StorageRepository {
  final List<String> uploaded = [];
  final List<String> deleted = [];

  /// Якщо задано, завантаження завершується цією помилкою.
  Object? uploadFailure;

  @override
  Future<StoredFile> uploadReceipt({
    required String userId,
    required String purchaseId,
    required File file,
  }) async {
    final error = uploadFailure;
    if (error != null) {
      throw error;
    }
    final path = 'users/$userId/receipts/${purchaseId}_${uploaded.length}.jpg';
    uploaded.add(path);
    return StoredFile(url: 'https://storage.test/$path', path: path);
  }

  @override
  Future<StoredFile> uploadAvatar({
    required String userId,
    required File file,
  }) async {
    final error = uploadFailure;
    if (error != null) {
      throw error;
    }
    final path = 'users/$userId/avatar.jpg';
    uploaded.add(path);
    return StoredFile(url: 'https://storage.test/$path', path: path);
  }

  @override
  Future<void> delete(String path) async => deleted.add(path);
}

/// Профіль, який нікуди не записується.
class InMemoryUserProfileRepository implements UserProfileRepository {
  final List<String> ensured = [];

  @override
  Future<void> ensureProfile(AppUser user) async => ensured.add(user.uid);

  @override
  Future<void> updateName({required String uid, required String fullName}) async {}

  @override
  Future<void> updatePhoto({required String uid, required String? photoUrl}) async {}
}
