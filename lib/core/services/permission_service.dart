import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

enum PermissionHealth {
  granted,
  limited,
  denied,
  permanentlyDenied;

  bool get isUsable => this == granted || this == limited;

  String get label => switch (this) {
        PermissionHealth.granted => 'Granted',
        PermissionHealth.limited => 'Limited (Selected)',
        PermissionHealth.denied => 'Denied',
        PermissionHealth.permanentlyDenied => 'Blocked in Settings',
      };
}

class PermissionService {
  const PermissionService();

  PermissionHealth _mapStatus(PermissionStatus status) {
    if (status.isGranted) return PermissionHealth.granted;
    if (status.isLimited) return PermissionHealth.limited;
    if (status.isPermanentlyDenied || status.isRestricted) {
      return PermissionHealth.permanentlyDenied;
    }
    return PermissionHealth.denied;
  }

  Future<PermissionHealth> checkNotificationStatus() async {
    return _mapStatus(await Permission.notification.status);
  }

  Future<PermissionHealth> requestNotification() async {
    return _mapStatus(await Permission.notification.request());
  }

  Future<PermissionHealth> checkPhotosStatus() async {
    final photos = await Permission.photos.status;
    if (photos.isGranted || photos.isLimited) {
      return _mapStatus(photos);
    }
    final storage = await Permission.storage.status;
    if (storage.isGranted) return PermissionHealth.granted;
    return _mapStatus(photos);
  }

  Future<PermissionHealth> requestPhotos() async {
    final photos = await Permission.photos.request();
    if (photos.isGranted || photos.isLimited) {
      return _mapStatus(photos);
    }
    final storage = await Permission.storage.request();
    if (storage.isGranted) return PermissionHealth.granted;
    return _mapStatus(photos);
  }

  Future<PermissionHealth> checkVideosStatus() async {
    final videos = await Permission.videos.status;
    if (videos.isGranted || videos.isLimited) {
      return _mapStatus(videos);
    }
    final storage = await Permission.storage.status;
    if (storage.isGranted) return PermissionHealth.granted;
    return _mapStatus(videos);
  }

  Future<PermissionHealth> requestVideos() async {
    final videos = await Permission.videos.request();
    if (videos.isGranted || videos.isLimited) {
      return _mapStatus(videos);
    }
    final storage = await Permission.storage.request();
    if (storage.isGranted) return PermissionHealth.granted;
    return _mapStatus(videos);
  }

  Future<PermissionHealth> checkLocationStatus() async {
    return _mapStatus(await Permission.locationWhenInUse.status);
  }

  Future<PermissionHealth> requestLocation() async {
    return _mapStatus(await Permission.locationWhenInUse.request());
  }

  Future<bool> openSystemSettings() => openAppSettings();
}

final permissionServiceProvider = Provider<PermissionService>((ref) {
  return const PermissionService();
});
