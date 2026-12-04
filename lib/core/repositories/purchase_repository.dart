import '../models/purchase.dart';

/// Контракт сховища покупок. BLoC працює лише з цим інтерфейсом, тому
/// Firestore можна замінити на іншу базу даних без змін у логіці.
// + BLoC залежить від інтерфейсу, а не від Firestore. Тому в тестах підставляю InMemoryPurchaseRepository, і мережа не потрібна.
abstract interface class PurchaseRepository {
  /// Одноразове завантаження всіх покупок поточного користувача.
  Future<List<Purchase>> loadAll();

  /// Потік покупок: перший елемент приходить одразу з локального кешу,
  /// далі – після кожної зміни в базі (також з інших пристроїв).
  Stream<List<Purchase>> watchAll();

  Future<void> add(Purchase purchase);

  Future<void> update(Purchase purchase);

  Future<void> delete(String id);
}

/// Створює репозиторій для конкретного користувача. Колекція покупок
/// належить акаунту, тому репозиторій створюється після входу.
typedef PurchaseRepositoryFactory = PurchaseRepository Function(String userId);
