part of 'create_purchase_bloc.dart';

sealed class CreatePurchaseEvent {
  const CreatePurchaseEvent();
}

/// Користувач натиснув «Зберегти» у формі нової покупки.
class CreatePurchaseSubmitted extends CreatePurchaseEvent {
  final Purchase purchase;

  /// Фото чека, вибране з камери чи галереї; null, якщо його немає.
  final File? receipt;

  const CreatePurchaseSubmitted(this.purchase, {this.receipt});
}
