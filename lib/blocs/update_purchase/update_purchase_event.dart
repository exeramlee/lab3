part of 'update_purchase_bloc.dart';

sealed class UpdatePurchaseEvent {
  const UpdatePurchaseEvent();
}

/// Користувач натиснув «Зберегти» у формі редагування.
class UpdatePurchaseSubmitted extends UpdatePurchaseEvent {
  /// Покупка зі зміненими полями; receiptUrl/receiptPath — поточні.
  final Purchase purchase;

  /// Нове фото чека замість поточного; null, якщо фото не змінювали.
  final File? newReceipt;

  /// Прибрати поточне фото, не додаючи нового.
  final bool removeReceipt;

  const UpdatePurchaseSubmitted(
    this.purchase, {
    this.newReceipt,
    this.removeReceipt = false,
  });
}
