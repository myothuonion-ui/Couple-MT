import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:couple_mt/core/config/env_config.dart';

class CloudMediaException implements Exception {
  const CloudMediaException(this.message);
  final String message;

  @override
  String toString() => message;
}

class UploadedMediaResult {
  const UploadedMediaResult({
    required this.url,
    this.thumbnailUrl,
  });

  final String url;
  final String? thumbnailUrl;
}

class CloudMediaService {
  CloudMediaService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<UploadedMediaResult> uploadFile({
    required File file,
    required bool isVideo,
  }) async {
    final provider = EnvConfig.cloudStorageProvider.toLowerCase().trim();
    if (provider == 'supabase') {
      return _uploadToSupabase(file: file, isVideo: isVideo);
    }
    return _uploadToCloudinary(file: file, isVideo: isVideo);
  }

  Future<UploadedMediaResult> _uploadToCloudinary({
    required File file,
    required bool isVideo,
  }) async {
    if (!EnvConfig.isCloudinaryConfigured) {
      throw const CloudMediaException(
        'Cloudinary is not configured in .env (CLOUDINARY_CLOUD_NAME / CLOUDINARY_UPLOAD_PRESET).',
      );
    }

    final resourceType = isVideo ? 'video' : 'image';
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${EnvConfig.cloudinaryCloudName}/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = EnvConfig.cloudinaryUploadPreset
      ..fields['folder'] = 'couple_mt'
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamed = await request.send().timeout(const Duration(seconds: 90));
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CloudMediaException(
        'Cloudinary upload failed (${response.statusCode}).',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final secureUrl = json['secure_url'] as String?;
    if (secureUrl == null || secureUrl.isEmpty) {
      throw const CloudMediaException('Cloudinary did not return a URL.');
    }

    String? thumbnailUrl;
    if (isVideo && secureUrl.contains('.')) {
      thumbnailUrl = secureUrl.replaceFirst(RegExp(r'\.[^.]+$'), '.jpg');
    }

    return UploadedMediaResult(url: secureUrl, thumbnailUrl: thumbnailUrl);
  }

  Future<UploadedMediaResult> _uploadToSupabase({
    required File file,
    required bool isVideo,
  }) async {
    if (!EnvConfig.isSupabaseConfigured) {
      throw const CloudMediaException(
        'Supabase Storage is not configured in .env (SUPABASE_URL / SUPABASE_ANON_KEY).',
      );
    }

    final baseUrl = EnvConfig.supabaseUrl.replaceAll(RegExp(r'/+$'), '');
    final bucket = EnvConfig.supabaseMediaBucket;
    final filename = file.path.split(Platform.pathSeparator).last;
    final sanitizedName = filename.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final objectPath =
        '${isVideo ? "videos" : "photos"}/${DateTime.now().millisecondsSinceEpoch}_$sanitizedName';

    final uri = Uri.parse('$baseUrl/storage/v1/object/$bucket/$objectPath');
    final bytes = await file.readAsBytes();

    final response = await _client
        .post(
          uri,
          headers: <String, String>{
            'apikey': EnvConfig.supabaseAnonKey,
            'Authorization': 'Bearer ${EnvConfig.supabaseAnonKey}',
            'Content-Type': isVideo ? 'video/mp4' : 'image/jpeg',
            'x-upsert': 'true',
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 90));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CloudMediaException(
        'Supabase upload failed (${response.statusCode}).',
      );
    }

    final publicUrl = '$baseUrl/storage/v1/object/public/$bucket/$objectPath';
    return UploadedMediaResult(url: publicUrl);
  }
}

final cloudMediaServiceProvider = Provider<CloudMediaService>((ref) {
  return CloudMediaService();
});
