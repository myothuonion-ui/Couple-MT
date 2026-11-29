import 'package:cloud_firestore/cloud_firestore.dart';

/// Real-time remote feature toggles controlled by the Admin in
/// Firestore `app_settings/media_access`.
class MediaAccessSettings {
  const MediaAccessSettings({
    required this.allowPhotos,
    required this.allowVideos,
    required this.allowLocationSharing,
    required this.allowNotifications,
    this.updatedAt,
    this.updatedBy,
  });

  /// Fail-closed default used before Firestore emits or when locked.
  const MediaAccessSettings.locked()
      : allowPhotos = false,
        allowVideos = false,
        allowLocationSharing = false,
        allowNotifications = false,
        updatedAt = null,
        updatedBy = null;

  final bool allowPhotos;
  final bool allowVideos;
  final bool allowLocationSharing;
  final bool allowNotifications;
  final DateTime? updatedAt;
  final String? updatedBy;

  bool get hasAnyMediaAccess => allowPhotos || allowVideos;

  factory MediaAccessSettings.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (!doc.exists || data == null) {
      return const MediaAccessSettings.locked();
    }

    final rawUpdatedAt = data['updatedAt'];
    return MediaAccessSettings(
      allowPhotos: data['allow_photos'] as bool? ?? false,
      allowVideos: data['allow_videos'] as bool? ?? false,
      allowLocationSharing: data['allow_location_sharing'] as bool? ?? false,
      allowNotifications: data['allow_notifications'] as bool? ?? false,
      updatedAt: rawUpdatedAt is Timestamp ? rawUpdatedAt.toDate() : null,
      updatedBy: data['updatedBy'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'allow_photos': allowPhotos,
      'allow_videos': allowVideos,
      'allow_location_sharing': allowLocationSharing,
      'allow_notifications': allowNotifications,
      'updatedAt': FieldValue.serverTimestamp(),
      if (updatedBy != null) 'updatedBy': updatedBy,
    };
  }
}
