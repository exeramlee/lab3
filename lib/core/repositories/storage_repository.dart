import 'dart:io';

/// Файл, завантажений у хмарне сховище.
class StoredFile {
  /// Публічне посилання для показу (з токеном доступу).
  final String url;

  /// Шлях у bucket: за ним файл видаляють або замінюють.
  final String path;

  const StoredFile({required this.url, required this.path});
}

/// Контракт хмарного сховища файлів. BLoC працює з ним, а не з Firebase.
abstract interface class StorageRepository {
  /// Завантажує фото чека покупки [purchaseId] користувача [userId].
  Future<StoredFile> uploadReceipt({
    required String userId,
    required String purchaseId,
    required File file,
  });

  /// Завантажує фото профілю користувача [userId]. Файл один на користувача:
  /// нове фото замінює попереднє, тому сміття у сховищі не лишається.
  Future<StoredFile> uploadAvatar({required String userId, required File file});

  /// Видаляє файл за шляхом. Відсутній файл помилкою не вважається.
  Future<void> delete(String path);
}
