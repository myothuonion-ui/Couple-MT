import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'package:couple_mt/core/models/app_user.dart';
import 'package:couple_mt/core/providers/preferences_provider.dart';
import 'package:couple_mt/core/services/cloud_media_service.dart';
import 'package:couple_mt/core/theme/glass_card.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/home/models/couple_profile.dart';
import 'package:couple_mt/features/home/providers/home_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.currentUser});

  final AppUser currentUser;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _uploadingCover = false;

  Future<void> _pickAnniversaryDate(CoupleProfile profile) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: profile.anniversaryDate,
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    await ref.read(homeRepositoryProvider).updateAnniversaryDate(picked);
  }

  Future<void> _editCoupleName(CoupleProfile profile) async {
    final controller = TextEditingController(text: profile.coupleName);
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Couple Title'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Title',
            hintText: 'e.g. M & T Forever',
          ),
          maxLength: 32,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved != null && saved.isNotEmpty) {
      await ref.read(homeRepositoryProvider).updateCoupleName(saved);
    }
  }

  Future<void> _pickCoverPhoto() async {
    if (_uploadingCover) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1920,
    );
    if (picked == null) return;

    setState(() => _uploadingCover = true);
    try {
      await ref
          .read(homeRepositoryProvider)
          .updateCoverPhotoFile(File(picked.path));
    } on CloudMediaException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to upload cover photo.')),
      );
    } finally {
      if (mounted) setState(() => _uploadingCover = false);
    }
  }

  Future<void> _openMoodSheet(AppUser me) async {
    const emojis = ['❤️', '🥰', '😊', '🥺', '😴', '☕', '🌧️', '✨'];
    var selectedEmoji = me.moodEmoji ?? '❤️';
    final controller = TextEditingController(text: me.moodText ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Update Your Daily Mood',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: emojis.map((emoji) {
                      final selected = emoji == selectedEmoji;
                      return ChoiceChip(
                        label: Text(emoji, style: const TextStyle(fontSize: 20)),
                        selected: selected,
                        onSelected: (_) =>
                            setModalState(() => selectedEmoji = emoji),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Short Status',
                      hintText: 'Missing you, drinking coffee...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final mediaAccess =
                            ref.read(mediaAccessProvider).valueOrNull;
                        final prefs = ref.read(userPreferencesProvider);
                        final notify =
                            (mediaAccess?.allowNotifications ?? false) &&
                                !prefs.muteMoodAlerts;

                        await ref.read(homeRepositoryProvider).updateMyMood(
                              uid: me.uid,
                              senderName: me.displayName,
                              emoji: selectedEmoji,
                              moodText: controller.text,
                              partnerUid: me.partnerUid,
                              notifyPartner: notify,
                            );
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Sync Mood Now'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(coupleProfileProvider);
    final me = ref.watch(currentAppUserProvider).valueOrNull ?? widget.currentUser;
    final partner = ref.watch(partnerUserProvider).valueOrNull;
    final prefs = ref.watch(userPreferencesProvider);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final profile = profileAsync.valueOrNull ?? CoupleProfile.defaults();
    final annivText = DateFormat('MMM d, yyyy').format(profile.anniversaryDate);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // Cover Photo + Glassmorphism D-Day Header
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: SizedBox(
            height: 290,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (profile.coverPhotoUrl != null &&
                    profile.coverPhotoUrl!.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: profile.coverPhotoUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => _FallbackCover(colors: colors),
                  )
                else
                  _FallbackCover(colors: colors),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.12),
                        Colors.black.withValues(alpha: 0.58),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Edit Couple Name',
                        onPressed: () => _editCoupleName(profile),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: 'Change Cover Photo',
                        onPressed: _uploadingCover ? null : _pickCoverPhoto,
                        icon: _uploadingCover
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.photo_camera_rounded, size: 18),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: GlassCard(
                    padding: const EdgeInsets.all(18),
                    borderRadius: 22,
                    onTap: () => _pickAnniversaryDate(profile),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              profile.coupleName,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Since $annivText',
                              style: textTheme.labelMedium?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          prefs.dDayFormat == DDayFormat.totalDays
                              ? '${profile.totalDaysTogether} Days Together'
                              : profile.formattedYearMonthDay(),
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _MilestonePill(
                              icon: Icons.auto_awesome_rounded,
                              label:
                                  '${profile.nextHundredMilestone} Days in ${profile.daysUntilNextHundred}d',
                            ),
                            _MilestonePill(
                              icon: Icons.cake_rounded,
                              label:
                                  'Year ${profile.nextYearNumber} in ${profile.daysUntilNextAnniversary}d',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Daily Mood Sync Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Daily Mood Sync',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            TextButton.icon(
              onPressed: () => _openMoodSheet(me),
              icon: const Icon(Icons.add_reaction_rounded, size: 18),
              label: const Text('Update Mine'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MoodCard(
                label: '${me.displayName} (You)',
                emoji: me.moodEmoji ?? '❤️',
                status: me.moodText?.isNotEmpty == true
                    ? me.moodText!
                    : 'Tap to set mood',
                updatedAt: me.moodUpdatedAt,
                onTap: () => _openMoodSheet(me),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MoodCard(
                label: partner?.displayName ?? 'Partner',
                emoji: partner?.moodEmoji ?? '🌙',
                status: partner == null
                    ? 'Partner not linked yet'
                    : (partner.moodText?.isNotEmpty == true
                        ? partner.moodText!
                        : 'No mood set yet'),
                updatedAt: partner?.moodUpdatedAt,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FallbackCover extends StatelessWidget {
  const _FallbackCover({required this.colors});

  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primary.withValues(alpha: 0.72),
            colors.secondary.withValues(alpha: 0.78),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.favorite_rounded,
          size: 72,
          color: Colors.white.withValues(alpha: 0.28),
        ),
      ),
    );
  }
}

class _MilestonePill extends StatelessWidget {
  const _MilestonePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: colors.primaryContainer.withValues(alpha: 0.65),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.onPrimaryContainer),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _MoodCard extends StatelessWidget {
  const _MoodCard({
    required this.label,
    required this.emoji,
    required this.status,
    this.updatedAt,
    this.onTap,
  });

  final String label;
  final String emoji;
  final String status;
  final DateTime? updatedAt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final timeStr =
        updatedAt != null ? DateFormat('HH:mm').format(updatedAt!) : '--:--';

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              Text(
                timeStr,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            status,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
