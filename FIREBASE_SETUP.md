# Налаштування Firebase для ЛР № 4

Без цих кроків проєкт не збереться: Gradle вимагає файл `android/app/google-services.json`.

## 1. Створити проєкт

1. Відкрити [Firebase Console](https://console.firebase.google.com/) і натиснути **Create a project**.
2. Назва – наприклад, `garantiya-lab4`.
3. На кроці Google Analytics залишити його **увімкненим** і вибрати або створити акаунт Analytics.

## 2. Додати Android-застосунок

1. На сторінці проєкту натиснути значок **Android**.
2. Android package name: `com.antonchyk.lab4` (саме так, інакше збірка впаде).
3. App nickname: `Гарантія`. SHA-1 для входу за email не потрібен.
4. Скачати `google-services.json` і покласти його в `lab4/android/app/`.
5. Наступні кроки майстра пропустити: Gradle-плагіни вже підключено.

## 3. Увімкнути сервіси

1. **Build → Authentication → Get started → Sign-in method → Email/Password → Enable → Save**.
2. **Run → Crashlytics → Enable Crashlytics** (або **Release & Monitor → Crashlytics**, залежно від меню).

## 4. Заповнити `lib/firebase_options.dart`

Замінити п'ять значень `REPLACE_WITH_...` даними з `google-services.json`:

| Поле у `firebase_options.dart` | Поле у `google-services.json` |
| --- | --- |
| `apiKey` | `client[0].api_key[0].current_key` |
| `appId` | `client[0].client_info.mobilesdk_app_id` |
| `messagingSenderId` | `project_info.project_number` |
| `projectId` | `project_info.project_id` |
| `storageBucket` | `project_info.storage_bucket` |

## 5. Запустити

Відкрити папку `lab4` в Android Studio або VS Code, вибрати емулятор Pixel 6 і запустити застосунок.

```bash
flutter pub get
flutter run
```

Перший запуск debug-збірки на емуляторі може тривати 15–20 секунд.

## 6. Дані для скриншотів у звіт

**Analytics (рис. 1).** Звичайні звіти оновлюються до 24 годин, тому для швидкої перевірки ввімкнути DebugView:

```bash
adb shell setprop debug.firebase.analytics.app com.antonchyk.lab4
```

Потім перезапустити застосунок, виконати кілька дій і відкрити **Analytics → DebugView**.

**Crashlytics (рис. 2).** Увійти в застосунок, відкрити **Профіль** і прокрутити донизу:

1. Натиснути **Надіслати нефатальну помилку**.
2. Натиснути **Викликати збій застосунку**.
3. Запустити застосунок ще раз: звіти надсилаються після повторного запуску.
4. Через кілька хвилин відкрити **Crashlytics** у консолі.

**Authentication (рис. 3).** Сторінка **Authentication → Sign-in method**.
