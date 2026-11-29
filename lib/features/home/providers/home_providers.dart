import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:couple_mt/core/services/cloud_media_service.dart';
import 'package:couple_mt/core/services/onesignal_service.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/home/models/couple_profile.dart';

final coupleProfileProvider = StreamProvider<CoupleProfile>((ref) {
  final currentUser = ref.watch(currentAppUserProvider).valueOrNull;
  if (currentUser == null) {
    return Stream<CoupleProfile>.value(CoupleProfile.defaults());
  }

  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('app_settings')
      .doc('couple_profile')
      .snapshots()
      .map(CoupleProfile.fromFirestore)
      .transform(
        StreamTransformer<CoupleProfile, CoupleProfile>.fromHandlers(
          handleError: (error, stackTrace, sink) {
            sink.add(CoupleProfile.defaults());
          },
        ),
      );
});

class HomeRepository {
  HomeRepository({
    required FirebaseFirestore firestore,
    required CloudMediaService cloudMediaService,
    required OneSignalService oneSignalService,
  })  : _firestore = firestore,
        _cloudMediaService = cloudMediaService,
        _oneSignalService = oneSignalService;

  final FirebaseFirestore _firestore;
  final CloudMediaService _cloudMediaService;
  final OneSignalService _oneSignalService;

  DocumentReference<Map<String, dynamic>> get _profileDoc =>
      _firestore.collection('app_settings').doc('couple_profile');

  Future<void> updateAnniversaryDate(DateTime date) async {
    await _profileDoc.set(
      <String, dynamic>{
        'anniversaryDate': Timestamp.fromDate(
          DateTime(date.year, date.month, date.day),
        ),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> updateCoupleName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _profileDoc.set(
      <String, dynamic>{
        'coupleName': trimmed,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> updateCoverPhotoFile(File file) async {
    final uploaded = await _cloudMediaService.uploadFile(
      file: file,
      isVideo: false,
    );
    await _profileDoc.set(
      <String, dynamic>{
        'coverPhotoUrl': uploaded.url,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> updateCoverPhotoUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    await _profileDoc.set(
      <String, dynamic>{
        'coverPhotoUrl': trimmed,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> updateMyMood({
    required String uid,
    required String senderName,
    required String emoji,
    required String moodText,
    required String? partnerUid,
    required bool notifyPartner,
  }) async {
    final cleanedText = moodText.trim();
    await _firestore.collection('users').doc(uid).set(
      <String, dynamic>{
        'moodEmoji': emoji,
        'moodText': cleanedText,
        'moodUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    if (notifyPartner) {
      await _oneSignalService.sendNotificationToPartner(
        partnerUid: partnerUid,
        title: '$senderName updated mood $emoji',
        body: cleanedText.isEmpty ? 'Thinking of you' : cleanedText,
        adminNotificationsEnabled: true,
      );
    }
  }
}

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return HomeRepository(
    firestore: ref.watch(firestoreProvider),
    cloudMediaService: ref.watch(cloudMediaServiceProvider),
    oneSignalService: ref.watch(oneSignalServiceProvider),
  );
});
