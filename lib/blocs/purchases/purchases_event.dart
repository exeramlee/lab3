part of 'purchases_bloc.dart';

/// Події списку покупок: усе, що користувач чи система просять BLoC зробити.
sealed class PurchasesEvent {
  const PurchasesEvent();
}

/// Підписатися на список (початкове завантаження і pull-to-refresh).
class PurchasesStarted extends PurchasesEvent {
  const PurchasesStarted();
}

/// Прийшов новий список із бази (внутрішня подія потоку).
class PurchasesReceived extends PurchasesEvent {
  final List<Purchase> items;

  const PurchasesReceived(this.items);
}

/// Потік покупок завершився помилкою (внутрішня подія).
class PurchasesFailed extends PurchasesEvent {
  const PurchasesFailed();
}

class PurchaseDeleted extends PurchasesEvent {
  final String id;

  const PurchaseDeleted(this.id);
}

class PurchasesQueryChanged extends PurchasesEvent {
  final String query;

  const PurchasesQueryChanged(this.query);
}

class PurchasesFilterChanged extends PurchasesEvent {
  final PurchaseFilter filter;

  const PurchasesFilterChanged(this.filter);
}

class PurchasesSortChanged extends PurchasesEvent {
  final PurchaseSort sort;

  const PurchasesSortChanged(this.sort);
}
