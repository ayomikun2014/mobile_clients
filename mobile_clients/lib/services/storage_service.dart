import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../utils/error_messages.dart';

/// Storage helper using Supabase Storage buckets.
class StorageService {
  StorageService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  final _uuid = const Uuid();

  /// Storage bucket names.
  static const String profileImagesBucket = 'profile_images';
  static const String portfolioBucket = 'portfolio';
  static const String bookingImagesBucket = 'booking_images';
  static const String reviewPhotosBucket = 'review_photos';

  /// Upload a user profile photo and return its public URL.
  Future<String> uploadProfileImage({
    required String userId,
    required File file,
  }) async {
    _validateImageFile(file);
    final ext = _extension(file.path);
    final path = '$userId/profile.$ext';
    return _uploadFile(bucketName: profileImagesBucket, path: path, file: file);
  }

  /// Upload a portfolio image for an artisan.
  Future<String> uploadPortfolioImage({
    required String artisanId,
    required File file,
  }) async {
    _validateImageFile(file);
    final ext = _extension(file.path);
    final fileName = '${_uuid.v4()}.$ext';
    final path = '$artisanId/$fileName';
    return _uploadFile(bucketName: portfolioBucket, path: path, file: file);
  }

  /// Upload portfolio image bytes (works cross-platform including Web).
  Future<String> uploadPortfolioImageBytes({
    required String artisanId,
    required Uint8List bytes,
    String filenameExtension = 'jpg',
  }) async {
    if (bytes.length > AppConfig.maxImageBytes) {
      final maxMb = AppConfig.maxImageBytes / (1024 * 1024);
      throw StorageValidationException(
        'Image exceeds the ${maxMb.toStringAsFixed(0)} MB size limit.',
      );
    }
    final fileName = '${_uuid.v4()}.$filenameExtension';
    final path = '$artisanId/$fileName';
    try {
      await _client.storage
          .from(portfolioBucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: _contentTypeForExtension(filenameExtension),
              upsert: true,
            ),
          );
      return _client.storage.from(portfolioBucket).getPublicUrl(path);
    } on StorageException catch (e) {
      throw StorageUploadException(AppError.message(e));
    } catch (e) {
      throw StorageUploadException(AppError.message(e));
    }
  }

  /// Upload an image attached to a booking.
  Future<String> uploadBookingImage({
    required String bookingId,
    required File file,
  }) async {
    _validateImageFile(file);
    final ext = _extension(file.path);
    final fileName = '${_uuid.v4()}.$ext';
    final path = '$bookingId/$fileName';
    return _uploadFile(bucketName: bookingImagesBucket, path: path, file: file);
  }

  /// Upload a photo attached to a review.
  Future<String> uploadReviewPhoto({
    required String reviewId,
    required File file,
  }) async {
    _validateImageFile(file);
    final ext = _extension(file.path);
    final fileName = '${_uuid.v4()}.$ext';
    final path = '$reviewId/$fileName';
    return _uploadFile(bucketName: reviewPhotosBucket, path: path, file: file);
  }

  /// Delete a file from Storage using bucket and path.
  Future<void> deleteFile(String bucketName, String path) async {
    if (path.trim().isEmpty) return;
    try {
      await _client.storage.from(bucketName).remove([path]);
    } catch (e) {
      // Not a fatal error if already removed.
    }
  }

  /// Validate file extension and size against [AppConfig] limits.
  void _validateImageFile(File file) {
    if (!file.existsSync()) {
      throw StorageValidationException('File does not exist.');
    }

    final ext = _extension(file.path);
    if (!AppConfig.allowedImageExtensions.contains(ext)) {
      throw StorageValidationException(
        'Unsupported image type ".$ext". '
        'Allowed: ${AppConfig.allowedImageExtensions.join(", ")}.',
      );
    }

    final bytes = file.lengthSync();
    if (bytes > AppConfig.maxImageBytes) {
      final maxMb = AppConfig.maxImageBytes / (1024 * 1024);
      throw StorageValidationException(
        'Image exceeds the ${maxMb.toStringAsFixed(0)} MB size limit.',
      );
    }
  }

  String _extension(String filePath) {
    final dotIndex = filePath.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == filePath.length - 1) return '';
    return filePath.substring(dotIndex + 1).toLowerCase();
  }

  Future<String> _uploadFile({
    required String bucketName,
    required String path,
    required File file,
  }) async {
    try {
      await _client.storage
          .from(bucketName)
          .upload(
            path,
            file,
            fileOptions: FileOptions(
              contentType: _contentTypeForExtension(_extension(file.path)),
              upsert: true,
            ),
          );

      return _client.storage.from(bucketName).getPublicUrl(path);
    } on StorageException catch (e) {
      throw StorageUploadException(AppError.message(e));
    } catch (e) {
      throw StorageUploadException(AppError.message(e));
    }
  }

  String _contentTypeForExtension(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }
}

/// Thrown when a local file fails validation before upload.
class StorageValidationException implements Exception {
  StorageValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Thrown when Supabase Storage rejects an upload or delete operation.
class StorageUploadException implements Exception {
  StorageUploadException(this.message);
  final String message;

  @override
  String toString() => message;
}
