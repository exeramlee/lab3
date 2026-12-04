part of 'update_purchase_bloc.dart';

sealed class UpdatePurchaseState {
  const UpdatePurchaseState();
}

class UpdatePurchaseInitialState extends UpdatePurchaseState {
  const UpdatePurchaseInitialState();
}

class PurchaseUpdatingState extends UpdatePurchaseState {
  const PurchaseUpdatingState();
}

class PurchaseUpdateErrorState extends UpdatePurchaseState {
  final String message;

  const PurchaseUpdateErrorState(this.message);
}

class PurchaseUpdateSuccessState extends UpdatePurchaseState {
  final Purchase purchase;

  const PurchaseUpdateSuccessState(this.purchase);
}
