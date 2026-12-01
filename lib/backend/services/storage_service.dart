import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Servicio de almacenamiento de archivos en Supabase Storage.
class StorageService {
  SupabaseClient get _client => SupabaseConfig.client;

  /// Sube una fotografía conservando su formato y devuelve la URL pública.
  Future<String> uploadCakeImage(File imageFile) async {
    final userId = SupabaseConfig.currentUserId;
    if (userId == null) {
      throw StateError('Inicia sesión para subir imágenes.');
    }

    final extension = path.extension(imageFile.path).toLowerCase();
    const allowed = {'.jpg', '.jpeg', '.png', '.webp', '.gif'};
    if (!allowed.contains(extension)) {
      throw ArgumentError('Formato no compatible. Usa JPG, PNG o WebP.');
    }

    final contentType = switch (extension) {
      '.png' => 'image/png',
      '.webp' => 'image/webp',
      '.gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    final fileName =
        '$userId/${DateTime.now().microsecondsSinceEpoch}$extension';

    await _client.storage.from(SupabaseConfig.bucketCakeImages).upload(
      fileName,
      imageFile,
      fileOptions: FileOptions(
        cacheControl: '3600',
        upsert: false,
        contentType: contentType,
      ),
    );

    return _client.storage
        .from(SupabaseConfig.bucketCakeImages)
        .getPublicUrl(fileName);
  }

  Future<String> uploadAvatar(File imageFile, String userId) async {
    final extension = path.extension(imageFile.path).toLowerCase();
    final safeExtension = {'.png', '.webp'}.contains(extension)
        ? extension
        : '.jpg';
    final fileName = '$userId/avatar$safeExtension';

    await _client.storage.from(SupabaseConfig.bucketAvatars).upload(
      fileName,
      imageFile,
      fileOptions: const FileOptions(
        cacheControl: '3600',
        upsert: true,
      ),
    );

    return _client.storage
        .from(SupabaseConfig.bucketAvatars)
        .getPublicUrl(fileName);
  }

  Future<void> deleteCakeImage(String path) async {
    await _client.storage.from(SupabaseConfig.bucketCakeImages).remove([path]);
  }

  Future<void> deleteAvatar(String path) async {
    await _client.storage.from(SupabaseConfig.bucketAvatars).remove([path]);
  }

  String getCakeImageUrl(String path) => _client.storage
      .from(SupabaseConfig.bucketCakeImages)
      .getPublicUrl(path);

  String getAvatarUrl(String path) => _client.storage
      .from(SupabaseConfig.bucketAvatars)
      .getPublicUrl(path);

  Future<List<String>> listFiles(String bucket, {String? path}) async {
    final response = await _client.storage.from(bucket).list(path: path);
    return response.map((file) => file.name).toList();
  }
}
