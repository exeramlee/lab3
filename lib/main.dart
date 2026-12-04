import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/repositories/firebase_auth_repository.dart';
import 'core/repositories/firestore_purchase_repository.dart';
import 'core/repositories/firestore_user_profile_repository.dart';
import 'core/repositories/supabase_storage_repository.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crash_reporter.dart';
import 'core/services/reminder_service.dart';
import 'firebase_options.dart';
import 'supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.log('Запуск: ${AppConfig.appName}, середовище ${AppConfig.env}');
  // + Firebase ініціалізується один раз у main (Auth, Firestore).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Помилки, перехоплені Flutter-фреймворком.
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  // Необроблені асинхронні помилки кореневого ізоляту.
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    FirebaseCrashlytics.instance.recordError(error, stackTrace, fatal: true);
    return true;
  };

  // Локальне сховище: лише налаштування інтерфейсу. Покупки й профіль
  // тепер у Cloud Firestore, фото чеків – у Supabase Storage (ЛР № 6).
  final preferences = await SharedPreferences.getInstance();

  // Файли (фото чеків) зберігає Supabase Storage.
  // + Supabase ініціалізується для Storage (фото чеків).
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  final crashReporter = FirebaseCrashReporter();
  final firestore = FirebaseFirestore.instance;

  runApp(
    WarrantyApp(
      authRepository: FirebaseAuthRepository(crashReporter: crashReporter),
      analytics: FirebaseAnalyticsService(),
      crashReporter: crashReporter,
      preferences: preferences,
      purchaseRepositoryFactory: (userId) =>
          FirestorePurchaseRepository(firestore, userId: userId),
      storageRepository: SupabaseStorageRepository(Supabase.instance.client.storage),
      userProfileRepository: FirestoreUserProfileRepository(firestore),
      // + Сервіси створюються один раз у main і йдуть через Provider; у тестах підставляються заглушки.
      reminderService: LocalReminderService(),
    ),
  );
}
