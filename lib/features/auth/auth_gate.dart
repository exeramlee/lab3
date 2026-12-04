import 'dart:async';

import 'package:flutter/material.dart';
import '../main/reminder_sync.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/profile/profile_cubit.dart';
import '../../blocs/purchases/purchases_bloc.dart';
import '../../blocs/settings/settings_cubit.dart';
import '../../blocs/submission_status.dart';
import '../../core/models/app_user.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/repositories/purchase_repository.dart';
import '../../core/repositories/settings_repository.dart';
import '../../core/repositories/storage_repository.dart';
import '../../core/repositories/user_profile_repository.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/crash_reporter.dart';
import '../../core/widgets/widgets.dart';
import '../main/main_shell.dart';
import 'login_screen.dart';

/// Показує екран входу або головний екран залежно від стану AuthBloc.
/// Вхід і вихід змінюють екран автоматично, а сеанс зберігається
/// між запусками застосунку (ФВ-2). Тут також показуються повідомлення
/// про результат операцій автентифікації.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        // Зміна акаунта: аналітика, збереження email, повідомлення.
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, current) =>
              previous.status != current.status ||
              previous.user?.uid != current.user?.uid,
          listener: _onAccountChanged,
        ),
        // Результат операцій (вхід, реєстрація, вихід, відновлення пароля).
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, current) =>
              current.submission != previous.submission &&
              (current.submission == SubmissionStatus.success ||
                  current.submission == SubmissionStatus.failure),
          listener: _onOperationFinished,
        ),
      ],

      ////////////Залежно від стану показую завантаження, вхід або головний екран///
      child: BlocBuilder<AuthBloc, AuthState>(
        buildWhen: (previous, current) =>
            previous.status != current.status || previous.user != current.user,
        builder: (context, state) {
          final user = state.user;
          return switch (state.status) {
            AuthStatus.unknown => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            AuthStatus.unauthenticated => const LoginScreen(),
            AuthStatus.authenticated => _UserScope(
              // Новий ключ створює нові BLoC для іншого акаунта.
              key: ValueKey(user!.uid),
              user: user,
            ),
          };
        },
      ),
    );
  }

  void _onAccountChanged(BuildContext context, AuthState state) {
    final user = state.user;
    final analytics = context.read<AnalyticsService>();
    unawaited(analytics.setUserId(user?.uid));
    unawaited(context.read<CrashReporter>().setUserId(user?.uid));

    if (user == null) {
      unawaited(analytics.logScreen(AppRoutes.login));
      return;
    }
    unawaited(context.read<SettingsCubit>().rememberEmail(user.email));
    unawaited(_ensureProfile(context, user));

    // Сеанс відновлено без явного входу.
    if (state.operation == null) {
      ScaffoldMessenger.of(
        context,
      ).showMessage('Сеанс відновлено: ${user.fullName}');
    }
  }

  /// Створює документ профілю в Firestore після першого входу (ФВ-1).
  /// Збій (наприклад, немає мережі) не блокує роботу застосунку.
  Future<void> _ensureProfile(BuildContext context, AppUser user) async {
    final profiles = context.read<UserProfileRepository>();
    final crashReporter = context.read<CrashReporter>();
    try {
      await profiles.ensureProfile(user);
    } on Object catch (error, stackTrace) {
      await crashReporter.recordNonFatal(
        error,
        stackTrace,
        reason: 'Не вдалося зберегти профіль у Firestore',
      );
    }
  }

  void _onOperationFinished(BuildContext context, AuthState state) {
    final messenger = ScaffoldMessenger.of(context);
    if (state.submission == SubmissionStatus.failure) {
      // Помилки конкретних полів показують самі форми.
      final failure = state.failure;
      if (failure != null && failure.field == null) {
        messenger.showMessage(failure.message);
      }
      return;
    }
    switch (state.operation) {
      case AuthOperation.signIn:
        messenger.showMessage('Вхід виконано');
      case AuthOperation.signUp:
        messenger.showMessage('Акаунт створено');
      case AuthOperation.signOut:
        messenger.showMessage('Ви вийшли з акаунта');
      case AuthOperation.resetPassword:
        // Firebase не розкриває, чи зареєстрований email, тому текст нейтральний.
        messenger.showMessage(
          'Якщо акаунт із цим email існує, посилання надіслано на пошту',
        );
      case null:
        break;
    }
  }
}

/// BLoC і репозиторії, що живуть, поки користувач увійшов в акаунт.
class _UserScope extends StatelessWidget {
  final AppUser user;

  const _UserScope({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    // + Репозиторій прив'язаний до користувача: його колекція users/{uid}/purchases, шлях формується автоматично.
    return RepositoryProvider<PurchaseRepository>(
      create: (context) =>
          context.read<PurchaseRepositoryFactory>()(user.uid),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<PurchasesBloc>(
            create: (context) => PurchasesBloc(
              // + PurchasesBloc отримує репозиторій і сховище та одразу стартує подією PurchasesStarted. read бере об'єкт один раз і не стежить за змінами.
              repository: context.read<PurchaseRepository>(),
              storage: context.read<StorageRepository>(),
              settings: context.read<SettingsRepository>(),
            )..add(const PurchasesStarted()),
          ),
          BlocProvider<ProfileCubit>(
            create: (context) => ProfileCubit(
              repository: context.read(),
              profiles: context.read<UserProfileRepository>(),
              storage: context.read<StorageRepository>(),
              userId: user.uid,
              analytics: context.read<AnalyticsService>(),
            ),
          ),
        ],
        ///Передаю поточного користувача екранам///////////
        child: Provider<AppUser>.value(
          value: user,
          child: const ReminderSync(child: MainShell()),
        ),
      ),
    );
  }
}
