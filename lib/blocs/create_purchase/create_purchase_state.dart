part of 'create_purchase_bloc.dart';

sealed class CreatePurchaseState {
  const CreatePurchaseState();
}

class CreatePurchaseInitialState extends CreatePurchaseState {
  const CreatePurchaseInitialState();
}

/// Йде завантаження фото та запис у базу: форма блокує кнопку.
class PurchaseCreatingState extends CreatePurchaseState {
  const PurchaseCreatingState();
}

class PurchaseCreateErrorState extends CreatePurchaseState {
  final String message;

  const PurchaseCreateErrorState(this.message);
}

class PurchaseCreateSuccessState extends CreatePurchaseState {
  final Purchase purchase;

  const PurchaseCreateSuccessState(this.purchase);
}
