part of 'purchases_bloc.dart';

enum PurchasesStatus { initial, loading, loaded, failure }

/// Фільтр за станом гарантії.
enum PurchaseFilter {
  all('Усі'),
  active('Діють'),
  expiring('Спливають'),
  expired('Закінчились');

  final String label;

  const PurchaseFilter(this.label);
}

/// Порядок сортування списку покупок.
enum PurchaseSort {
  newest('Спочатку нові'),
  oldest('Спочатку старі'),
  warrantyEnd('За кінцем гарантії'),
  name('За назвою'),
  priceDesc('Спочатку дорогі');

  final String label;

  const PurchaseSort(this.label);
}

/// Єдиний незмінний стан списку покупок. Відфільтрований і відсортований
/// список (visible) обчислюється із items, query, filter та sort.
/// Що зараз відомо: список, пошук, фільтр, помилка///
class PurchasesState {
  final PurchasesStatus status;
  final List<Purchase> items;
  final String query;
  final PurchaseFilter filter;
  final PurchaseSort sort;

  /// Повідомлення про помилку операції; null, якщо помилки немає.
  final String? error;

  const PurchasesState({
    this.status = PurchasesStatus.initial,
    this.items = const [],
    this.query = '',
    this.filter = PurchaseFilter.all,
    this.sort = PurchaseSort.newest,
    this.error,
  });

  /// Копія зі змінами. Помилка скидається, якщо не передати нову.
  PurchasesState copyWith({
    PurchasesStatus? status,
    List<Purchase>? items,
    String? query,
    PurchaseFilter? filter,
    PurchaseSort? sort,
    String? error,
  }) {
    return PurchasesState(
      status: status ?? this.status,
      items: items ?? this.items,
      query: query ?? this.query,
      filter: filter ?? this.filter,
      sort: sort ?? this.sort,
      error: error,
    );
  }

  Purchase? byId(String id) {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  /// Покупки після пошуку, фільтра та сортування (екран «Покупки»).
  List<Purchase> get visible {
    final text = query.trim().toLowerCase();
    final result = items.where((purchase) {
      final matchesFilter = switch (filter) {
        PurchaseFilter.all => true,
        PurchaseFilter.active => purchase.status == WarrantyStatus.active,
        PurchaseFilter.expiring => purchase.status == WarrantyStatus.expiring,
        PurchaseFilter.expired => purchase.status == WarrantyStatus.expired,
      };
      final matchesQuery =
          text.isEmpty ||
          purchase.name.toLowerCase().contains(text) ||
          purchase.store.toLowerCase().contains(text);
      return matchesFilter && matchesQuery;
    }).toList();

    result.sort(switch (sort) {
      PurchaseSort.newest => (a, b) => b.purchasedAt.compareTo(a.purchasedAt),
      PurchaseSort.oldest => (a, b) => a.purchasedAt.compareTo(b.purchasedAt),
      PurchaseSort.warrantyEnd =>
        (a, b) => a.warrantyEndsAt.compareTo(b.warrantyEndsAt),
      PurchaseSort.name =>
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      PurchaseSort.priceDesc => (a, b) => b.amount.compareTo(a.amount),
    });
    return result;
  }

  /// Гарантії за датою завершення: спочатку ті, що закінчуються раніше.
  List<Purchase> get byWarrantyEnd => [...items]
    ..sort((a, b) => a.warrantyEndsAt.compareTo(b.warrantyEndsAt));

  /// Гарантії, що спливають найближчим часом.
  List<Purchase> get expiringSoon => [
    for (final purchase in byWarrantyEnd)
      if (purchase.status == WarrantyStatus.expiring) purchase,
  ];
}
