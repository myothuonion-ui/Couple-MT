import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import 'package:couple_mt/core/models/app_user.dart';
import 'package:couple_mt/core/services/permission_service.dart';
import 'package:couple_mt/core/theme/glass_card.dart';
import 'package:couple_mt/features/admin/providers/admin_providers.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';

class AdminControlScreen extends ConsumerStatefulWidget {
  const AdminControlScreen({super.key, required this.currentUser});

  final AppUser currentUser;

  @override
  ConsumerState<AdminControlScreen> createState() => _AdminControlScreenState();
}

class _AdminControlScreenState extends ConsumerState<AdminControlScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _unlocked = false;
  bool _checkingAuth = true;
  bool _deviceSupported = false;
  String? _authMessage;

  PermissionHealth _notifHealth = PermissionHealth.denied;
  PermissionHealth _photosHealth = PermissionHealth.denied;
  PermissionHealth _videosHealth = PermissionHealth.denied;
  PermissionHealth _locationHealth = PermissionHealth.denied;

  @override
  void initState() {
    super.initState();
    if (widget.currentUser.isAdmin) {
      _authenticate();
      _refreshPermissions();
    }
  }

  Future<void> _authenticate() async {
    setState(() {
      _checkingAuth = true;
      _authMessage = null;
    });

    try {
      final supported = await _localAuth.isDeviceSupported();
      _deviceSupported = supported;

      if (!supported) {
        if (mounted) {
          setState(() {
            _checkingAuth = false;
            _authMessage =
                'No screen lock or biometric enrolled on this device.';
          });
        }
        return;
      }

      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Unlock Couple MT Admin Control Center',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );

      if (mounted) {
        setState(() {
          _unlocked = didAuthenticate;
          _checkingAuth = false;
          if (!didAuthenticate) {
            _authMessage = 'Authentication cancelled. Tap Unlock to retry.';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _checkingAuth = false;
          _authMessage = 'Biometric check unavailable on this device.';
        });
      }
    }
  }

  Future<void> _refreshPermissions() async {
    final perm = ref.read(permissionServiceProvider);
    final notif = await perm.checkNotificationStatus();
    final photos = await perm.checkPhotosStatus();
    final videos = await perm.checkVideosStatus();
    final location = await perm.checkLocationStatus();

    if (mounted) {
      setState(() {
        _notifHealth = notif;
        _photosHealth = photos;
        _videosHealth = videos;
        _locationHealth = location;
      });
    }
  }

  Future<void> _setToggle(String field, bool value) async {
    try {
      await ref.read(adminRepositoryProvider).updateToggle(
            field: field,
            value: value,
            adminUid: widget.currentUser.uid,
          );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update setting in Firestore.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (!widget.currentUser.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Restricted')),
        body: Center(
          child: GlassCard(
            child: Text(
              'Admin privileges required.',
              style: textTheme.titleMedium?.copyWith(color: colors.error),
            ),
          ),
        ),
      );
    }

    if (!_unlocked) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Admin Control Center',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: GlassCard(
                padding: const EdgeInsets.all(26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.fingerprint_rounded,
                        size: 54, color: colors.primary),
                    const SizedBox(height: 16),
                    Text(
                      'Admin Security Gate',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _authMessage ??
                          'Verify with fingerprint, face, or device PIN.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (_checkingAuth)
                      const CircularProgressIndicator()
                    else ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _authenticate,
                          icon: const Icon(Icons.lock_open_rounded),
                          label: const Text('Unlock Admin Center'),
                        ),
                      ),
                      if (!_deviceSupported) ...[
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () => setState(() => _unlocked = true),
                          child: const Text('Continue (No Device Lock Set)'),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final mediaAccessAsync = ref.watch(mediaAccessProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Admin Control Center',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_rounded, color: colors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Real-Time Remote Switches',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Changes apply instantly on both devices via Firestore.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  mediaAccessAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (_, __) =>
                        const Text('Failed to read media_access doc.'),
                    data: (access) => Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Allow Photos Vault'),
                          subtitle: const Text('app_settings/media_access.allow_photos'),
                          value: access.allowPhotos,
                          onChanged: (v) => _setToggle('allow_photos', v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Allow Videos Vault'),
                          subtitle: const Text('app_settings/media_access.allow_videos'),
                          value: access.allowVideos,
                          onChanged: (v) => _setToggle('allow_videos', v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Allow Location Sharing'),
                          subtitle: const Text(
                              'app_settings/media_access.allow_location_sharing'),
                          value: access.allowLocationSharing,
                          onChanged: (v) =>
                              _setToggle('allow_location_sharing', v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Allow Push Notifications'),
                          subtitle: const Text(
                              'app_settings/media_access.allow_notifications'),
                          value: access.allowNotifications,
                          onChanged: (v) =>
                              _setToggle('allow_notifications', v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Device Permission Monitor',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh',
                        onPressed: _refreshPermissions,
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    title: 'Notifications (POST_NOTIFICATIONS)',
                    health: _notifHealth,
                    onRequest: () async {
                      await ref
                          .read(permissionServiceProvider)
                          .requestNotification();
                      await _refreshPermissions();
                    },
                  ),
                  _PermissionRow(
                    title: 'Photos (Android 13–16)',
                    health: _photosHealth,
                    onRequest: () async {
                      await ref.read(permissionServiceProvider).requestPhotos();
                      await _refreshPermissions();
                    },
                  ),
                  _PermissionRow(
                    title: 'Videos (Android 13–16)',
                    health: _videosHealth,
                    onRequest: () async {
                      await ref.read(permissionServiceProvider).requestVideos();
                      await _refreshPermissions();
                    },
                  ),
                  _PermissionRow(
                    title: 'Location (Fine / Coarse)',
                    health: _locationHealth,
                    onRequest: () async {
                      await ref
                          .read(permissionServiceProvider)
                          .requestLocation();
                      await _refreshPermissions();
                    },
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => ref
                          .read(permissionServiceProvider)
                          .openSystemSettings(),
                      icon: const Icon(Icons.settings_applications_rounded),
                      label: const Text('Open Android App Settings'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.title,
    required this.health,
    required this.onRequest,
  });

  final String title;
  final PermissionHealth health;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final badgeColor = health.isUsable ? colors.tertiary : colors.error;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  health.label,
                  style: TextStyle(
                    fontSize: 12,
                    color: badgeColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (!health.isUsable)
            TextButton(
              onPressed: onRequest,
              child: const Text('Grant'),
            )
          else
            Icon(Icons.check_circle_rounded, color: badgeColor, size: 20),
        ],
      ),
    );
  }
}
