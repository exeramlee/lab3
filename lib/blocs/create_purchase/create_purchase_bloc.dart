import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/models/purchase.dart';
import '../../core/repositories/purchase_repository.dart';
import '../../core/repositories/storage_repository.dart';

part 'create_purchase_event.dart';
part 'create_purchase_state.dart';

/// Створення покупки (ФВ-6, ФВ-10): спочатку фото чека завантажується
/// у Storage, потім документ покупки записується у Firestore. Якщо запис
/// у базу не вдався, щойно завантажене фото видаляється, щоб у сховищі
/// не лишалося файлів без покупки.
class CreatePurchaseBloc
    extends Bloc<CreatePurchaseEvent, CreatePurchaseState> {
  final PurchaseRepository _purchases;
  final StorageRepository _storage;
  final String _userId;

  CreatePurchaseBloc({
    required this._purchases,
    required this._storage,
    required this._userId,
  }) : super(const CreatePurchaseInitialState()) {
    // + Подія CreatePurchaseSubmitted; стани: Creating -> Success або Error.
    on<CreatePurchaseSubmitted>(_onSubmitted);
  }

  Future<void> _onSubmitted(
    CreatePurchaseSubmitted event,
    Emitter<CreatePurchaseState> emit,
  ) async {
    emit(const PurchaseCreatingState());
    StoredFile? uploaded;
    try {
      var purchase = event.purchase;
      final receipt = event.receipt;
      // + Спочатку вантажиться фото, URL і path потрапляють у покупку.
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
      }
      // + Потім запис документа у Firestore.
      await _purchases.add(purchase);
      emit(PurchaseCreateSuccessState(purchase));
    } on Object {
      // + Запис у базу не вдався — видаляю щойно завантажене фото, щоб не лишався файл-сирота.
      if (uploaded != null) {
        await _discard(uploaded.path);
      }
      emit(const PurchaseCreateErrorState('Не вдалося зберегти покупку'));
    }
  }

  Future<void> _discard(String path) async {
    try {
      await _storage.delete(path);
    } on Object {
      // Основна помилка важливіша за помилку прибирання.
    }
  }
}
