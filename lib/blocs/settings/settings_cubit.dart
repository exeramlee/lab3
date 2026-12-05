import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/repositories/settings_repository.dart';

/// Налаштування застосунку, що переживають перезапуск.
class SettingsState {
  final bool remindersEnabled;
  final String lastEmail;

  const SettingsState({
    required this.remindersEnabled,
    required this.lastEmail,
  });
}

/// Cubit – спрощений BLoC без подій: стан змінюють прямі виклики методів.
/// Для двох простих налаштувань цього достатньо.
class SettingsCubit extends Cubit<SettingsState> {
  final SettingsRepository _repository;

  SettingsCubit(this._repository)
    : super(
        SettingsState(
          remindersEnabled: _repository.remindersEnabled,
          lastEmail: _repository.lastEmail,
        ),
      );

  Future<void> setRemindersEnabled(bool value) async {
    emit(SettingsState(remindersEnabled: value, lastEmail: state.lastEmail));
    await _repository.setRemindersEnabled(value);
  }

  /// Запам'ятовує email після успішного входу, щоб підставити його наступного разу.
  Future<void> rememberEmail(String email) async {
    emit(
      SettingsState(remindersEnabled: state.remindersEnabled, lastEmail: email),
    );
    await _repository.setLastEmail(email);
  }
}
