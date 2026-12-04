import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'blocs/auth/auth_bloc.dart';
import 'blocs/settings/settings_cubit.dart';
import 'core/config/app_config.dart';
import 'core/repositories/auth_repository.dart';
import 'core/repositories/purchase_repository.dart';
import 'core/repositories/settings_repository.dart';
import 'core/repositories/storage_repository.dart';
import 'core/repositories/user_profile_repository.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crash_reporter.dart';
import 'core/services/reminder_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_gate.dart';

/// Корінь застосунку. Тут створюються залежності й BLoC, потрібні всьому
/// застосунку: репозиторії (Provider / RepositoryProvider), AuthBloc та
/// SettingsCubit (BlocProvider). BLoC, що залежать від користувача,
/// створює AuthGate після входу.
class WarrantyApp extends StatelessWidget {
  final AuthRepository authRepository;
  final AnalyticsService analytics;
  final CrashReporter crashReporter;
  final SharedPreferences preferences;

  /// Хмарні сховища: покупки й профіль (Firestore), фото чеків (Storage).
  final PurchaseRepositoryFactory purchaseRepositoryFactory;
  final StorageRepository storageRepository;
  final UserProfileRepository userProfileRepository;

  /// Локальні нагадування про кінець гарантії (ФВ-11).
  final ReminderService reminderService;

  const WarrantyApp({
    super.key,
    required this.authRepository,
    required this.analytics,
    required this.crashReporter,
    required this.preferences,
    required this.purchaseRepositoryFactory,
    required this.storageRepository,
    required this.userProfileRepository,
    this.reminderService = const NoopReminderService(),
  });

  @override
  Widget build(BuildContext context) {
    ///реєструю спільні сервіси та сховище для всього застосунку//
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: authRepository),
        Provider<AnalyticsService>.value(value: analytics),
        Provider<CrashReporter>.value(value: crashReporter),
        Provider<ReminderService>.value(value: reminderService),
        Provider<SharedPreferences>.value(value: preferences),
        Provider<PurchaseRepositoryFactory>.value(
          value: purchaseRepositoryFactory,
        ),
        RepositoryProvider<StorageRepository>.value(value: storageRepository),
        RepositoryProvider<UserProfileRepository>.value(
          value: userProfileRepository,
        ),
        RepositoryProvider<SettingsRepository>(
          create: (_) => SettingsRepository(preferences),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (_) =>
                AuthBloc(repository: authRepository, analytics: analytics)
                  ..add(const AuthStarted()),
          ),
          BlocProvider<SettingsCubit>(
            create: (context) =>
                SettingsCubit(context.read<SettingsRepository>()),
          ),
        ],
        child: MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          // Для dev-збірки – помітний банер «DEV» у куті екрана.
          builder: (context, child) => AppConfig.isDevelopment
              ? Banner(
                  message: 'DEV',
                  location: BannerLocation.topEnd,
                  color: Colors.deepOrange,
                  child: child,
                )
              : child!,
          theme: AppTheme.light,
          navigatorObservers: analytics.navigatorObservers,
          home: const AuthGate(),
        ),
      ),
    );
  }
}
