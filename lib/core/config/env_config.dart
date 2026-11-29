/// Compile-time environment configuration loaded via:
/// `flutter run --dart-define-from-file=.env`
///
/// Never hardcode secrets in Dart files; `.env` is excluded via `.gitignore`.
abstract final class EnvConfig {
  static const String oneSignalAppId =
      String.fromEnvironment('ONESIGNAL_APP_ID');
  static const String oneSignalRestApiKey =
      String.fromEnvironment('ONESIGNAL_REST_API_KEY');

  static const String cloudStorageProvider = String.fromEnvironment(
    'CLOUD_STORAGE_PROVIDER',
    defaultValue: 'cloudinary',
  );

  static const String cloudinaryCloudName =
      String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
  static const String cloudinaryUploadPreset =
      String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET');

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String supabaseMediaBucket = String.fromEnvironment(
    'SUPABASE_MEDIA_BUCKET',
    defaultValue: 'couple-media',
  );

  static bool get isOneSignalConfigured =>
      oneSignalAppId.isNotEmpty && oneSignalRestApiKey.isNotEmpty;

  static bool get isCloudinaryConfigured =>
      cloudinaryCloudName.isNotEmpty && cloudinaryUploadPreset.isNotEmpty;

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      supabaseMediaBucket.isNotEmpty;
}
