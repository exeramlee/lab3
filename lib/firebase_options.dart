// Конфігурація Firebase для застосунку. Значення беруться з файлу
// android/app/google-services.json (або генеруються командою
// `flutterfire configure`).

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'Firebase налаштовано лише для Android – цільової платформи застосунку.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCLnotlSgBmefhiNTYekumPJ6ETzgj-JME',
    appId: '1:982290838134:android:5e0ab3415ac160c8112557',
    messagingSenderId: '982290838134',
    projectId: 'garantiya-lab4',
    storageBucket: 'garantiya-lab4.firebasestorage.app',
  );
}
