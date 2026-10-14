import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryService {
  CloudinaryService._();

  static final CloudinaryService instance =
  CloudinaryService._();

  // ============================================================
  // Cloudinary
  // ============================================================

  static const String cloudName = 'zvejrmgi';

  static const String uploadPreset =
      'chess_battle_profiles';

  // ============================================================
  // Upload Profile Image
  // ============================================================

  Future<String> uploadProfileImage({
    required File image,
  }) async {
    // ----------------------------------------------------------
    // Check file
    // ----------------------------------------------------------

    if (!await image.exists()) {
      throw CloudinaryException(
        'ملف الصورة غير موجود.',
      );
    }

    // ----------------------------------------------------------
    // Check size
    // ----------------------------------------------------------

    final fileSize =
    await image.length();

    const maxSize =
        5 * 1024 * 1024;

    if (fileSize > maxSize) {
      throw CloudinaryException(
        'حجم الصورة يجب ألا يتجاوز 5 ميجابايت.',
      );
    }

    // ----------------------------------------------------------
    // Check preset
    // ----------------------------------------------------------

    if (uploadPreset ==
        'YOUR_UNSIGNED_UPLOAD_PRESET') {
      throw CloudinaryException(
        'لم يتم ضبط Cloudinary Upload Preset.',
      );
    }

    // ----------------------------------------------------------
    // Cloudinary endpoint
    // ----------------------------------------------------------

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/'
          '$cloudName/image/upload',
    );

    try {
      // --------------------------------------------------------
      // Multipart Request
      // --------------------------------------------------------

      final request =
      http.MultipartRequest(
        'POST',
        uri,
      );

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          image.path,
        ),
      );

      request.fields[
      'upload_preset'] =
          uploadPreset;

      // --------------------------------------------------------
      // Send
      // --------------------------------------------------------

      final response =
      await request.send();

      final responseBody =
      await response
          .stream
          .bytesToString();

      Map<String, dynamic> data = {};

      try {
        final decoded =
        jsonDecode(
          responseBody,
        );

        if (decoded
        is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {}

      // --------------------------------------------------------
      // Success
      // --------------------------------------------------------

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        final secureUrl =
        data['secure_url']
        as String?;

        if (secureUrl == null ||
            secureUrl.isEmpty) {
          throw CloudinaryException(
            'تم رفع الصورة ولكن لم يتم الحصول على رابط الصورة.',
          );
        }

        return secureUrl;
      }

      // --------------------------------------------------------
      // Cloudinary Error
      // --------------------------------------------------------

      final errorMessage =
      data['error'] is Map
          ? data['error']['message']
          ?.toString()
          : null;

      throw CloudinaryException(
        errorMessage ??
            'فشل رفع الصورة إلى Cloudinary '
                '(HTTP ${response.statusCode}).',
      );
    } on CloudinaryException {
      rethrow;
    } catch (e) {
      throw CloudinaryException(
        'تعذر الاتصال بـ Cloudinary: $e',
      );
    }
  }
}

class CloudinaryException
    implements Exception {
  final String message;

  CloudinaryException(this.message);

  @override
  String toString() {
    return message;
  }
}