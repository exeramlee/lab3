import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'storage_repository.dart';

/// Фото чеків у Supabase Storage: bucket `receipts`, шлях
/// `users/{uid}/receipts/{purchaseId}_{час}.jpg`. Bucket публічний
/// (дозволено методичкою для навчальних цілей), тому посилання працює
/// без токена, а записувати й видаляти файли дозволяють політики
/// з supabase/storage_policies.sql.
// + Firebase Storage вимагає платного плану Blaze, тому Supabase (дозволено методичкою). Авторизація лишилась у Firebase.
class SupabaseStorageRepository implements StorageRepository {
  static const String bucket = 'receipts';

  final SupabaseStorageClient _storage;

  SupabaseStorageRepository(this._storage);

  @override
  Future<StoredFile> uploadReceipt({
    required String userId,
    required String purchaseId,
    required File file,
  }) async {
    // Унікальне ім'я не дає кешу показати старе фото після заміни,
    // а старий файл видаляється окремо.
    // + Шлях users/{uid}/receipts/... ; після upload повертаю публічний URL (getPublicUrl) і path.
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final path = 'users/$userId/receipts/${purchaseId}_$stamp.jpg';
    await _storage
        .from(bucket)
        .upload(
          path,
          file,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return StoredFile(
      url: _storage.from(bucket).getPublicUrl(path),
      path: path,
    );
  }

  /// Фото профілю: фіксований шлях `users/{uid}/avatar.jpg` із заміною
  /// (upsert). Мітка в посиланні не дає кешу показати старе фото.
  @override
  Future<StoredFile> uploadAvatar({
    required String userId,
    required File file,
  }) async {
    final path = 'users/$userId/avatar.jpg';
    await _storage
        .from(bucket)
        .upload(
          path,
          file,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            // + upsert: true перезаписує аватар; до URL додається ?v=<мітка>, щоб кеш не показував старе фото.
            upsert: true,
          ),
        );
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return StoredFile(
      url: '${_storage.from(bucket).getPublicUrl(path)}?v=$stamp',
      path: path,
    );
  }

  /// Supabase не вважає помилкою видалення неіснуючого файлу.
  @override
  Future<void> delete(String path) async {
    // + delete: remove([path]) — для цього в Supabase потрібні політики delete і select.
    await _storage.from(bucket).remove([path]);
  }
}
