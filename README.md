# Гарантія — менеджер гарантій і покупок

Кросплатформний застосунок на Flutter для обліку покупок, гарантійних строків і чеків.
Лабораторні роботи з дисципліни «Кросплатформне програмування», НУ «Львівська політехніка».

## ЛР № 6 — хмарні сервіси

Покупки зберігаються в Cloud Firestore (`users/{uid}/purchases`), профіль — у `users/{uid}`, фото чеків — у Supabase Storage (bucket `receipts`). Доступ до даних через репозиторії (`lib/core/repositories`), створення й редагування — `CreatePurchaseBloc` та `UpdatePurchaseBloc`.

- правила Firestore: [firestore.rules](firestore.rules) (опублікувати у консолі: Firestore → Rules);
- політики сховища: [supabase/storage_policies.sql](supabase/storage_policies.sql) (виконати в SQL Editor проєкту Supabase);
- адреса й публічний ключ Supabase: `lib/supabase_config.dart`;
- запуск без хмари: `flutter run -t lib/main_demo.dart` (репозиторії в пам’яті).

## ЛР № 4 — автентифікація та Firebase

Підключено Firebase Authentication, Analytics і Crashlytics: реєстрація, вхід, відновлення пароля, збереження сеансу, профіль, зміна пароля та валідація форм. Покупки поки беруться з `MockData`.

Перед першим запуском виконайте кроки з [FIREBASE_SETUP.md](FIREBASE_SETUP.md).

## ЛР № 3 — базова структура та основні екрани

Екрани реалізовано за макетами без бізнес-логіки (дані — hardcoded у `MockData`):

- вхід, реєстрація, відновлення пароля;
- головний екран із нижньою навігацією;
- профіль і зміна пароля;
- список покупок (пошук, фільтри), гарантії, деталі покупки, форма покупки.

## Структура

```
lib/
├── core/
│   ├── data/      # hardcoded-покупки, готові аватари
│   ├── errors/    # помилки автентифікації
│   ├── navigation/ # назви маршрутів
│   ├── models/    # моделі
│   ├── repositories/ # AuthRepository і реалізація на Firebase
│   ├── services/  # Analytics, Crashlytics
│   ├── theme/     # кольори, відступи, ThemeData
│   ├── utils/     # валідатори форм
│   └── widgets/   # повторно використовувані віджети
└── features/      # екрани за функціями (auth, home, main, profile, purchases, warranties)
```

## Запуск

```bash
flutter pub get
flutter run
```
