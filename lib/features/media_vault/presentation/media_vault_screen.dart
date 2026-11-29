import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';

import 'package:couple_mt/core/models/media_access_settings.dart';
import 'package:couple_mt/core/services/cloud_media_service.dart';
import 'package:couple_mt/core/services/permission_service.dart';
import 'package:couple_mt/core/theme/glass_card.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/media_vault/models/media_item.dart';
import 'package:couple_mt/features/media_vault/providers/media_vault_providers.dart';
import 'package:couple_mt/features/media_vault/presentation/video_player_screen.dart';

class MediaVaultScreen extends ConsumerStatefulWidget {
  const MediaVaultScreen({super.key});

  @override
  ConsumerState<MediaVaultScreen> createState() => _MediaVaultScreenState();
}

class _MediaVaultScreenState extends ConsumerState<MediaVaultScreen> {
  bool _uploading = false;

  Future<void> _pickAndUpload({required bool isVideo}) async {
    final me = ref.read(currentAppUserProvider).valueOrNull;
    if (me == null || _uploading) return;

    final picker = ImagePicker();
    final picked = isVideo
        ? await picker.pickVideo(source: ImageSource.gallery)
        : await picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
            maxWidth: 1920,
          );
    if (picked == null) return;

    setState(() => _uploading = true);
    try {
      await ref.read(mediaVaultRepositoryProvider).uploadMedia(
            file: File(picked.path),
            isVideo: isVideo,
            uploadedBy: me.uid,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${isVideo ? "Video" : "Photo"} uploaded to Shared Cloud Album!',
          ),
        ),
      );
    } on CloudMediaException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload failed. Check your connection.')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showUploadSheet(MediaAccessSettings access) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (access.allowPhotos)
              ListTile(
                leading: const Icon(Icons.photo_rounded),
                title: const Text('Upload Photo to Cloud Album'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickAndUpload(isVideo: false);
                },
              ),
            if (access.allowVideos)
              ListTile(
                leading: const Icon(Icons.videocam_rounded),
                title: const Text('Upload Video to Cloud Album'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickAndUpload(isVideo: true);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaAccessAsync = ref.watch(mediaAccessProvider);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return mediaAccessAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const Center(
        child: Text('Unable to verify media access status.'),
      ),
      data: (access) {
        if (!access.hasAnyMediaAccess) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: GlassCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_rounded, size: 48, color: colors.error),
                    const SizedBox(height: 12),
                    Text(
                      'Media Vault Locked',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Admin has currently turned OFF photo and video access.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            floatingActionButton: FloatingActionButton.extended(
              onPressed: _uploading ? null : () => _showUploadSheet(access),
              icon: _uploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload_rounded),
              label: Text(_uploading ? 'Uploading...' : 'Upload'),
            ),
            body: Column(
              children: [
                const TabBar(
                  tabs: [
                    Tab(
                      icon: Icon(Icons.cloud_done_rounded),
                      text: 'Shared Cloud Album',
                    ),
                    Tab(
                      icon: Icon(Icons.perm_media_rounded),
                      text: 'Device Gallery',
                    ),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _CloudAlbumTab(access: access),
                      _DeviceGalleryTab(access: access),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CloudAlbumTab extends ConsumerWidget {
  const _CloudAlbumTab({required this.access});

  final MediaAccessSettings access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(mediaItemsProvider);
    final me = ref.watch(currentAppUserProvider).valueOrNull;
    final colors = Theme.of(context).colorScheme;

    return itemsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) =>
          const Center(child: Text('Unable to load cloud album.')),
      data: (items) {
        final filtered = items.where((item) {
          if (item.isVideo) return access.allowVideos;
          return access.allowPhotos;
        }).toList(growable: false);

        if (filtered.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No shared memories uploaded yet.\nTap Upload to add a photo or video.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final item = filtered[index];
            final canDelete =
                me != null && (me.isAdmin || item.uploadedBy == me.uid);

            return GestureDetector(
              onTap: () => _openItem(context, item),
              onLongPress: canDelete
                  ? () => _confirmDelete(context, ref, item)
                  : null,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.thumbnailUrl != null || !item.isVideo)
                      CachedNetworkImage(
                        imageUrl: item.thumbnailUrl ?? item.url,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(
                          color: colors.surfaceContainerHighest,
                          child: const Icon(Icons.broken_image_rounded),
                        ),
                      )
                    else
                      Container(
                        color: colors.surfaceContainerHighest,
                        child: Icon(Icons.movie_rounded,
                            size: 36, color: colors.primary),
                      ),
                    if (item.isVideo)
                      Center(
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.black54,
                          child: const Icon(Icons.play_arrow_rounded,
                              color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openItem(BuildContext context, MediaItem item) {
    if (item.isVideo) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VideoPlayerScreen(
            networkUrl: item.url,
            title: item.caption ?? 'Shared Video',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: InteractiveViewer(
              child: CachedNetworkImage(imageUrl: item.url),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    MediaItem item,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove from Shared Album?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(mediaVaultRepositoryProvider).deleteMediaItem(item.id);
    }
  }
}

class _DeviceGalleryTab extends ConsumerStatefulWidget {
  const _DeviceGalleryTab({required this.access});

  final MediaAccessSettings access;

  @override
  ConsumerState<_DeviceGalleryTab> createState() => _DeviceGalleryTabState();
}

class _DeviceGalleryTabState extends ConsumerState<_DeviceGalleryTab> {
  bool _loading = true;
  bool _hasAccess = false;
  bool _isLimited = false;
  List<AssetEntity> _assets = const <AssetEntity>[];

  @override
  void initState() {
    super.initState();
    _loadGallery();
  }

  @override
  void didUpdateWidget(covariant _DeviceGalleryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.access.allowPhotos != widget.access.allowPhotos ||
        oldWidget.access.allowVideos != widget.access.allowVideos) {
      _loadGallery();
    }
  }

  Future<void> _loadGallery() async {
    if (!mounted) return;
    setState(() => _loading = true);

    final permService = ref.read(permissionServiceProvider);
    final photoPerm = widget.access.allowPhotos
        ? await permService.requestPhotos()
        : PermissionHealth.denied;
    final videoPerm = widget.access.allowVideos
        ? await permService.requestVideos()
        : PermissionHealth.denied;

    final ps = await PhotoManager.requestPermissionExtend();
    final usable = ps.hasAccess || photoPerm.isUsable || videoPerm.isUsable;

    if (!usable) {
      if (mounted) {
        setState(() {
          _loading = false;
          _hasAccess = false;
          _assets = const <AssetEntity>[];
        });
      }
      return;
    }

    RequestType requestType = RequestType.common;
    if (widget.access.allowPhotos && !widget.access.allowVideos) {
      requestType = RequestType.image;
    } else if (!widget.access.allowPhotos && widget.access.allowVideos) {
      requestType = RequestType.video;
    }

    final paths = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: requestType,
    );

    final list = paths.isNotEmpty
        ? await paths.first.getAssetListPaged(page: 0, size: 60)
        : const <AssetEntity>[];

    if (mounted) {
      setState(() {
        _loading = false;
        _hasAccess = true;
        _isLimited = ps == PermissionState.limited ||
            photoPerm == PermissionHealth.limited ||
            videoPerm == PermissionHealth.limited;
        _assets = list;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_hasAccess) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.perm_media_outlined,
                    size: 42, color: colors.primary),
                const SizedBox(height: 12),
                const Text(
                  'Media permission is required to view your device gallery.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: _loadGallery,
                      child: const Text('Grant Access'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () => ref
                          .read(permissionServiceProvider)
                          .openSystemSettings(),
                      child: const Text('Settings'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        if (_isLimited)
          MaterialBanner(
            content: const Text(
              'Partial gallery access selected (Android 14–16).',
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await PhotoManager.presentLimited();
                  await _loadGallery();
                },
                child: const Text('Manage Selection'),
              ),
            ],
          ),
        Expanded(
          child: _assets.isEmpty
              ? const Center(child: Text('No photos or videos found.'))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: _assets.length,
                  itemBuilder: (context, index) {
                    final asset = _assets[index];
                    return _LocalAssetTile(asset: asset);
                  },
                ),
        ),
      ],
    );
  }
}

class _LocalAssetTile extends StatelessWidget {
  const _LocalAssetTile({required this.asset});

  final AssetEntity asset;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final file = await asset.file;
        if (file == null || !context.mounted) return;
        if (asset.type == AssetType.video) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => VideoPlayerScreen(
                localFile: file,
                title: asset.title ?? 'Device Video',
              ),
            ),
          );
        } else {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                backgroundColor: Colors.black,
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                ),
                body: Center(
                  child: InteractiveViewer(child: Image.file(file)),
                ),
              ),
            ),
          );
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<Uint8List?>(
              future: asset.thumbnailDataWithSize(
                const ThumbnailSize.square(300),
              ),
              builder: (context, snapshot) {
                final bytes = snapshot.data;
                if (bytes == null) {
                  return Container(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  );
                }
                return Image.memory(bytes, fit: BoxFit.cover);
              },
            ),
            if (asset.type == AssetType.video)
              const Center(
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.play_arrow_rounded, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
