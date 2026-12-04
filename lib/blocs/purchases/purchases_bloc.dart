import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/models/purchase.dart';
import '../../core/repositories/purchase_repository.dart';
import '../../core/repositories/settings_repository.dart';
import '../../core/repositories/storage_repository.dart';

part 'purchases_event.dart';
part 'purchases_state.dart';

/// Керує списком покупок: завантаження, видалення, пошук, фільтр і
/// сортування. Список приходить потоком із [PurchaseRepository] (Firestore),
/// тому після створення чи редагування покупки (CreatePurchaseBloc,
/// UpdatePurchaseBloc) він оновлюється сам. Вибрані фільтр і сортування
/// запам'ятовує [SettingsRepository].
class PurchasesBloc extends Bloc<PurchasesEvent, PurchasesState> {
  final PurchaseRepository _repository;
  final StorageRepository _storage;
  final SettingsRepository _settings;
  // + Підписку треба скасувати при закритті/перезапуску, щоб не було витоку.
  StreamSubscription<List<Purchase>>? _subscription;

  PurchasesBloc({
    required this._repository,
    required this._storage,
    required this._settings,
  }) : super(const PurchasesState()) {
    // + Кожній події відповідає свій обробник.
    on<PurchasesStarted>(_onStarted);
    on<PurchasesReceived>(
      (event, emit) =>
          emit(state.copyWith(status: PurchasesStatus.loaded, items: event.items)),
    );
    on<PurchasesFailed>(
      (event, emit) => emit(
        state.copyWith(
          status: PurchasesStatus.failure,
          error: 'Не вдалося завантажити покупки',
        ),
      ),
    );
    on<PurchaseDeleted>(_onDeleted);
    on<PurchasesQueryChanged>(
      (event, emit) => emit(state.copyWith(query: event.query)),
    );
    on<PurchasesFilterChanged>(_onFilterChanged);
    on<PurchasesSortChanged>(_onSortChanged);
  }

  Future<void> _onStarted(
    PurchasesStarted event,
    Emitter<PurchasesState> emit,
  ) async {
    // Відновлюємо збережені фільтр і сортування.
    final filter = PurchaseFilter.values.asNameMap()[_settings.purchasesFilter];
    final sort = PurchaseSort.values.asNameMap()[_settings.purchasesSort];
    emit(
      state.copyWith(
        status: PurchasesStatus.loading,
        filter: filter ?? state.filter,
        sort: sort ?? state.sort,
      ),
    );
    // Повторний запуск (pull-to-refresh) замінює стару підписку новою.
    await _subscription?.cancel();
    // + BLoC підписується на watchAll(): додали покупку — вона одразу з'явилась на головній, у покупках і в гарантіях.
    _subscription = _repository.watchAll().listen(
      (items) => add(PurchasesReceived(items)),
      onError: (Object error) => add(const PurchasesFailed()),
    );
  }

  Future<void> _onDeleted(
    PurchaseDeleted event,
    Emitter<PurchasesState> emit,
  ) async {
    // + Спочатку видаляється документ, потім файл чека зі сховища.
    final receiptPath = state.byId(event.id)?.receiptPath;
    try {
      await _repository.delete(event.id);
      // Фото чека видаляємо після запису: якщо база відмовила, фото лишається.
      if (receiptPath != null) {
        await _storage.delete(receiptPath);
      }
      // Новий список приходить із потоку, тут його оновлювати не потрібно.
    } on Object {
      emit(state.copyWith(error: 'Не вдалося видалити покупку'));
    }
  }

  Future<void> _onFilterChanged(
    PurchasesFilterChanged event,
    Emitter<PurchasesState> emit,
  ) async {
    emit(state.copyWith(filter: event.filter));
    await _settings.setPurchasesFilter(event.filter.name);
  }

  Future<void> _onSortChanged(
    PurchasesSortChanged event,
    Emitter<PurchasesState> emit,
  ) async {
    emit(state.copyWith(sort: event.sort));
    await _settings.setPurchasesSort(event.sort.name);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
