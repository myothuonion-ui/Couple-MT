import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:couple_mt/core/models/app_user.dart';
import 'package:couple_mt/core/providers/preferences_provider.dart';
import 'package:couple_mt/core/providers/theme_provider.dart';
import 'package:couple_mt/core/theme/app_theme.dart';
import 'package:couple_mt/core/theme/glass_card.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, required this.currentUser});

  final AppUser currentUser;

  static const _wallpapers = <(String, String)>[
    ('celestial_gradient', 'Celestial'),
    ('pastel_blush', 'Blush'),
    ('midnight_aurora', 'Aurora'),
    ('minimal_clean', 'Minimal'),
  ];

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out of Couple MT?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authServiceProvider).signOut();
      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appThemeModeProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final prefsNotifier = ref.read(userPreferencesProvider.notifier);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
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
                  Text(
                    'Account',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    currentUser.displayName,
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (currentUser.email != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      currentUser.email!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(
                      currentUser.isAdmin ? 'Admin' : 'Partner',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Appearance & Font Size
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<AppThemeMode>(
                    segments: const [
                      ButtonSegment<AppThemeMode>(
                        value: AppThemeMode.celestialDark,
                        icon: Icon(Icons.nights_stay_rounded),
                        label: Text('Celestial Dark'),
                      ),
                      ButtonSegment<AppThemeMode>(
                        value: AppThemeMode.softPastel,
                        icon: Icon(Icons.light_mode_rounded),
                        label: Text('Soft Pastel'),
                      ),
                    ],
                    selected: <AppThemeMode>{themeMode},
                    onSelectionChanged: (selection) {
                      ref
                          .read(appThemeModeProvider.notifier)
                          .setTheme(selection.first);
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Font Size',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      Text('${(prefs.fontScale * 100).round()}%'),
                    ],
                  ),
                  Slider(
                    value: prefs.fontScale,
                    min: 0.85,
                    max: 1.25,
                    divisions: 8,
                    onChanged: prefsNotifier.setFontScale,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Chat Wallpaper & D-Day Format
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Personalization',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Chat Wallpaper',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _wallpapers.map((entry) {
                      final (id, label) = entry;
                      return ChoiceChip(
                        label: Text(label),
                        selected: prefs.chatWallpaperId == id,
                        onSelected: (_) => prefsNotifier.setChatWallpaper(id),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text('D-Day Display Format',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SegmentedButton<DDayFormat>(
                    segments: const [
                      ButtonSegment(
                        value: DDayFormat.totalDays,
                        label: Text('Total Days'),
                      ),
                      ButtonSegment(
                        value: DDayFormat.yearMonthDay,
                        label: Text('Y / M / D'),
                      ),
                    ],
                    selected: <DDayFormat>{prefs.dDayFormat},
                    onSelectionChanged: (s) =>
                        prefsNotifier.setDDayFormat(s.first),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Notification Preferences
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notification Preferences',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mute Chat Push Alerts'),
                    value: prefs.muteChatAlerts,
                    onChanged: prefsNotifier.setMuteChatAlerts,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mute Note Update Alerts'),
                    value: prefs.muteNoteAlerts,
                    onChanged: prefsNotifier.setMuteNoteAlerts,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mute Mood Sync Alerts'),
                    value: prefs.muteMoodAlerts,
                    onChanged: prefsNotifier.setMuteMoodAlerts,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            OutlinedButton.icon(
              onPressed: () => _confirmSignOut(context, ref),
              icon: Icon(Icons.logout_rounded, color: colors.error),
              label: Text(
                'Sign Out',
                style: TextStyle(
                  color: colors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
