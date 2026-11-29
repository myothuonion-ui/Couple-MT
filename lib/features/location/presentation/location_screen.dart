import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import 'package:couple_mt/core/theme/glass_card.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/location/models/user_location.dart';
import 'package:couple_mt/features/location/providers/location_providers.dart';

class LocationScreen extends ConsumerStatefulWidget {
  const LocationScreen({super.key});

  @override
  ConsumerState<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends ConsumerState<LocationScreen> {
  final MapController _mapController = MapController();
  bool _busy = false;

  static const _fallbackCenter = LatLng(16.8409, 96.1735); // Yangon default

  static const ColorFilter _darkMapFilter = ColorFilter.matrix(<double>[
    -0.82, 0, 0, 0, 235,
    0, -0.82, 0, 0, 235,
    0, 0, -0.78, 0, 245,
    0, 0, 0, 1, 0,
  ]);

  void _moveTo(LatLng target) {
    _mapController.move(target, 15);
  }

  Future<void> _onToggleSharing(bool enabled) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final error =
          await ref.read(locationTrackerProvider.notifier).setSharingEnabled(
                enabled,
              );
      if (error != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onRefreshNow() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final error =
          await ref.read(locationTrackerProvider.notifier).refreshNow();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error ?? 'Location updated.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaAccess = ref.watch(mediaAccessProvider).valueOrNull;
    final me = ref.watch(currentAppUserProvider).valueOrNull;
    final partner = ref.watch(partnerUserProvider).valueOrNull;
    final myLoc = ref.watch(myLocationDocProvider).valueOrNull;
    final partnerLoc = ref.watch(partnerLocationDocProvider).valueOrNull;
    final isTrackingLocally = ref.watch(locationTrackerProvider);

    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final adminAllowsLocation = mediaAccess?.allowLocationSharing ?? false;
    final isSharingOn =
        adminAllowsLocation && ((myLoc?.isSharing ?? false) || isTrackingLocally);

    final initialCenter = (partnerLoc != null && partnerLoc.hasCoordinates)
        ? LatLng(partnerLoc.lat, partnerLoc.lng)
        : (myLoc != null && myLoc.hasCoordinates)
            ? LatLng(myLoc.lat, myLoc.lng)
            : _fallbackCenter;

    final markers = <Marker>[
      if (partnerLoc != null &&
          partnerLoc.isSharing &&
          partnerLoc.hasCoordinates)
        Marker(
          point: LatLng(partnerLoc.lat, partnerLoc.lng),
          width: 86,
          height: 76,
          child: _PinMarker(
            label: partner?.displayName ?? 'Partner',
            color: colors.primary,
            icon: Icons.favorite_rounded,
          ),
        ),
      if (myLoc != null && myLoc.isSharing && myLoc.hasCoordinates)
        Marker(
          point: LatLng(myLoc.lat, myLoc.lng),
          width: 80,
          height: 76,
          child: _PinMarker(
            label: me?.displayName ?? 'You',
            color: colors.tertiary,
            icon: Icons.person_pin_circle_rounded,
          ),
        ),
    ];

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: 13.5,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.couplemt.app',
              tileBuilder: isDark
                  ? (context, tileWidget, tile) => ColorFiltered(
                        colorFilter: _darkMapFilter,
                        child: tileWidget,
                      )
                  : null,
            ),
            MarkerLayer(markers: markers),
          ],
        ),

        // Partner Status Card (Top)
        Positioned(
          top: 12,
          left: 14,
          right: 14,
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            borderRadius: 20,
            child: _PartnerStatusBar(
              partnerName: partner?.displayName ?? 'Partner',
              partnerLoc: partnerLoc,
              onCenter: (partnerLoc != null &&
                      partnerLoc.isSharing &&
                      partnerLoc.hasCoordinates)
                  ? () => _moveTo(LatLng(partnerLoc.lat, partnerLoc.lng))
                  : null,
            ),
          ),
        ),

        // Sharing Controls Card (Bottom)
        Positioned(
          bottom: 14,
          left: 14,
          right: 14,
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            borderRadius: 22,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!adminAllowsLocation)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(Icons.lock_outline_rounded,
                            size: 16, color: colors.error),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Admin currently turned OFF global location sharing.',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Share My Location',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            isSharingOn
                                ? 'Battery-friendly (50m / 2m throttle)'
                                : 'Off — saves battery',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: isSharingOn,
                      onChanged: (!adminAllowsLocation || _busy)
                          ? null
                          : _onToggleSharing,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: (!adminAllowsLocation || _busy)
                            ? null
                            : _onRefreshNow,
                        icon: _busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.my_location_rounded, size: 18),
                        label: const Text('Update Now'),
                      ),
                    ),
                    if (myLoc != null && myLoc.hasCoordinates) ...[
                      const SizedBox(width: 10),
                      IconButton.filledTonal(
                        tooltip: 'Center on Me',
                        onPressed: () => _moveTo(LatLng(myLoc.lat, myLoc.lng)),
                        icon: const Icon(Icons.center_focus_strong_rounded),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PinMarker extends StatelessWidget {
  const _PinMarker({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 3),
        CircleAvatar(
          radius: 17,
          backgroundColor: color.withValues(alpha: 0.25),
          child: CircleAvatar(
            radius: 12,
            backgroundColor: color,
            child: Icon(icon, size: 14, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

class _PartnerStatusBar extends StatelessWidget {
  const _PartnerStatusBar({
    required this.partnerName,
    required this.partnerLoc,
    this.onCenter,
  });

  final String partnerName;
  final UserLocation? partnerLoc;
  final VoidCallback? onCenter;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final loc = partnerLoc;

    if (loc == null || !loc.isSharing || !loc.hasCoordinates) {
      return Row(
        children: [
          Icon(Icons.location_off_rounded, color: colors.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$partnerName is not sharing location right now.',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }

    final updatedText = loc.updatedAt != null
        ? DateFormat('HH:mm').format(loc.updatedAt!)
        : '--:--';
    final batteryStr =
        loc.batteryLevel != null ? '${loc.batteryLevel}%' : '--%';

    return Row(
      children: [
        Icon(Icons.favorite_rounded, color: colors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$partnerName • Updated $updatedText',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Row(
                children: [
                  Icon(
                    loc.isCharging
                        ? Icons.battery_charging_full_rounded
                        : Icons.battery_std_rounded,
                    size: 14,
                    color: colors.tertiary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Battery $batteryStr',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (onCenter != null)
          IconButton.filledTonal(
            tooltip: 'Locate Partner',
            onPressed: onCenter,
            icon: const Icon(Icons.near_me_rounded, size: 18),
          ),
      ],
    );
  }
}
