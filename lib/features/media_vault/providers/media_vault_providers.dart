import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:couple_mt/core/services/cloud_media_service.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/media_vault/models/media_item.dart';

final mediaItemsProvider = StreamProvider<List<MediaItem>>((ref) {
  final currentUser = ref.watch(currentAppUserProvider).valueOrNull;
  final access = ref.watch(mediaAccessProvider).valueOrNull;

  if (currentUser == null ||
      access == null ||
      (!currentUser.isAdmin && !access.hasAnyMediaAccess)) {
    return Stream<List<MediaItem>>.value(const <MediaItem>[]);
  }

  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('media_items')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map(MediaItem.fromFirestore)
            .where((item) {
              if (currentUser.isAdmin) return true;
              if (item.isVideo) return access.allowVideos;
              return access.allowPhotos;
            })
            .toList(growable: false),
      )
      .transform(
        StreamTransformer<List<MediaItem>, List<MediaItem>>.fromHandlers(
          handleError: (_, __, sink) => sink.add(const <MediaItem>[]),
        ),
      );
});

class MediaVaultRepository {
  MediaVaultRepository({
    required FirebaseFirestore firestore,
    required CloudMediaService cloudMediaService,
  })  : _firestore = firestore,
        _cloudMediaService = cloudMediaService;

  final FirebaseFirestore _firestore;
  final CloudMediaService _cloudMediaService;

  CollectionReference<Map<String, dynamic>> get _items =>
      _firestore.collection('media_items');

  Future<void> uploadMedia({
    required File file,
    required bool isVideo,
    required String uploadedBy,
    String? caption,
  }) async {
    final uploaded = await _cloudMediaService.uploadFile(
      file: file,
      isVideo: isVideo,
    );

    await _items.add(<String, dynamic>{
      'url': uploaded.url,
      'thumbnailUrl': uploaded.thumbnailUrl,
      'type': isVideo ? 'video' : 'photo',
      'caption': caption?.trim(),
      'uploadedBy': uploadedBy,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteMediaItem(String id) async {
    await _items.doc(id).delete();
  }
}

final mediaVaultRepositoryProvider = Provider<MediaVaultRepository>((ref) {
  return MediaVaultRepository(
    firestore: ref.watch(firestoreProvider),
    cloudMediaService: ref.watch(cloudMediaServiceProvider),
  );
});
