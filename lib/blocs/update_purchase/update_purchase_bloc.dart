import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/models/purchase.dart';
import '../../core/repositories/purchase_repository.dart';
import '../../core/repositories/storage_repository.dart';

part 'update_purchase_event.dart';
part 'update_purchase_state.dart';

/// Редагування покупки (ФВ-8, ФВ-10). Нове фото спочатку завантажується
/// у Storage, потім оновлюється документ у Firestore, і лише після цього
/// видаляється старе фото. Так при збої покупка не лишається без чека.
class UpdatePurchaseBloc
    extends Bloc<UpdatePurchaseEvent, UpdatePurchaseState> {
  final PurchaseRepository _purchases;
  final StorageRepository _storage;
  final String _userId;

  UpdatePurchaseBloc({
    required this._purchases,
    required this._storage,
    required this._userId,
  }) : super(const UpdatePurchaseInitialState()) {
    // + Подія UpdatePurchaseSubmitted; стани: Updating -> Success або Error.
    on<UpdatePurchaseSubmitted>(_onSubmitted);
  }

  Future<void> _onSubmitted(
    UpdatePurchaseSubmitted event,
    Emitter<UpdatePurchaseState> emit,
  ) async {
    emit(const PurchaseUpdatingState());
    final previousPath = event.purchase.receiptPath;
    StoredFile? uploaded;
    try {
      var purchase = event.purchase;
      final receipt = event.newReceipt;
      // + Нове фото вантажиться першим.
      if (receipt != null) {
        uploaded = await _storage.uploadReceipt(
          userId: _userId,
          purchaseId: purchase.id,
          file: receipt,
        );
        purchase = purchase.copyWith(
          receiptUrl: uploaded.url,
          receiptPath: uploaded.path,
        );
      // + removeReceipt: користувач може просто прибрати чек.
      } else if (event.removeReceipt) {
        purchase = purchase.copyWith(removeReceipt: true);
      }
      // + Оновлення документа у Firestore.
      await _purchases.update(purchase);

      // + Старий файл видаляється лише ПІСЛЯ успішного запису: якщо база не відповіла, старе фото лишається цілим.
      // Старе фото більше не потрібне: його замінили або прибрали.
      if (previousPath != null && (receipt != null || event.removeReceipt)) {
        await _discard(previousPath);
      }
      emit(PurchaseUpdateSuccessState(purchase));
    } on Object {
      // + Збій бази — прибираю нове фото, старе не чіпаю.
      if (uploaded != null) {
        await _discard(uploaded.path);
      }
      emit(const PurchaseUpdateErrorState('Не вдалося зберегти зміни'));
    }
  }

  Future<void> _discard(String path) async {
    try {
      await _storage.delete(path);
    } on Object {
      // Файл-«сирота» не повинен ламати успішне збереження.
    }
  }
}
