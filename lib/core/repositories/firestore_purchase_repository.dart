import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/purchase.dart';
import 'purchase_repository.dart';

/// Покупки в Cloud Firestore: підколекція `users/{uid}/purchases`.
/// Документ — це [Purchase] у вигляді Map; дату покупки Firestore зберігає
/// як Timestamp. Правила безпеки (firestore.rules) пускають лише власника.
class FirestorePurchaseRepository implements PurchaseRepository {
  final CollectionReference<Map<String, dynamic>> _collection;
  static const Duration _serverAckTimeout = Duration(seconds: 6);

  final String _userId;

  // + Підколекція users/{uid}/purchases: правила простіші, а запити не треба фільтрувати за користувачем.
  FirestorePurchaseRepository(FirebaseFirestore firestore, {required String userId})
    : _userId = userId,
      _collection = firestore
          .collection('users')
          .doc(userId)
          .collection('purchases');

  // + loadAll: get() читає колекцію один раз.
  @override
  Future<List<Purchase>> loadAll() async {
    final snapshot = await _collection.get();
    return _fromSnapshot(snapshot);
  }

  // + watchAll: snapshots() дає живий потік, тому список оновлюється сам, без ручного перезавантаження.
  @override
  Stream<List<Purchase>> watchAll() {
    return _collection.snapshots().map(_fromSnapshot);
  }

  // + add: doc(id).set(...), а не collection.add — id потрібен заздалегідь, бо входить у назву файлу чека.
  /// Документ створюється з готовим id, тому покупка й документ мають один ключ.
  @override
  Future<void> add(Purchase purchase) {
    return _commit(_collection.doc(purchase.id).set(_toMap(purchase, isNew: true)));
  }

  // + update: оновлюється той самий документ за id.
  @override
  Future<void> update(Purchase purchase) {
    return _commit(
      _collection.doc(purchase.id).update(_toMap(purchase, isNew: false)),
    );
  }

  // + delete: видаляє документ покупки (файл чека видаляє BLoC).
  @override
  Future<void> delete(String id) => _commit(_collection.doc(id).delete());

  // + _commit: запис завершується, коли відповість сервер. Без інтернету Future висів би вічно,
  // + тому очікування обмежене 6 секундами; локально дані вже в офлайн-кеші й синхронізуються пізніше.
  /// Future запису у Firestore завершується лише після відповіді сервера.
  /// Без мережі запис уже лежить у локальному кеші та черзі на відправку,
  /// тому через [_serverAckTimeout] вважаємо його прийнятим, а не зависаємо
  /// на екрані збереження. Помилки сервера (наприклад, відмова за правилами)
  /// приходять до завершення таймера й передаються далі.
  Future<void> _commit(Future<void> write) async {
    try {
      await write.timeout(_serverAckTimeout);
    } on TimeoutException {
      // Офлайн: синхронізація відбудеться, коли з'явиться мережа.
    }
  }

  List<Purchase> _fromSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final items = [for (final doc in snapshot.docs) _fromMap(doc.id, doc.data())];
    // Нові покупки зверху; порядок у базі не гарантований.
    items.sort((a, b) => b.purchasedAt.compareTo(a.purchasedAt));
    return items;
  }

  Purchase _fromMap(String id, Map<String, dynamic> data) {
    return Purchase(
      id: id,
      name: data['name'] as String,
      store: data['store'] as String,
      purchasedAt: (data['purchasedAt'] as Timestamp).toDate(),
      amount: (data['amount'] as num).toDouble(),
      warrantyMonths: (data['warrantyMonths'] as num).toInt(),
      notes: (data['notes'] as String?) ?? '',
      receiptUrl: data['receiptUrl'] as String?,
      receiptPath: data['receiptPath'] as String?,
    );
  }

  Map<String, dynamic> _toMap(Purchase purchase, {required bool isNew}) {
    return {
      'userId': _userId,
      'name': purchase.name,
      'store': purchase.store,
      'purchasedAt': Timestamp.fromDate(purchase.purchasedAt),
      'amount': purchase.amount,
      'warrantyMonths': purchase.warrantyMonths,
      'warrantyEndsAt': Timestamp.fromDate(purchase.warrantyEndsAt),
      'notes': purchase.notes,
      'receiptUrl': purchase.receiptUrl,
      'receiptPath': purchase.receiptPath,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
