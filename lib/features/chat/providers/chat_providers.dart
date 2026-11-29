import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:couple_mt/core/services/cloud_media_service.dart';
import 'package:couple_mt/core/services/onesignal_service.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/chat/models/chat_message.dart';

final chatLimitProvider = StateProvider<int>((ref) => 30);

final chatMessagesProvider = StreamProvider<List<ChatMessage>>((ref) {
  final currentUser = ref.watch(currentAppUserProvider).valueOrNull;
  if (currentUser == null) {
    return Stream<List<ChatMessage>>.value(const <ChatMessage>[]);
  }

  final limit = ref.watch(chatLimitProvider);
  final firestore = ref.watch(firestoreProvider);

  return firestore
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(ChatMessage.fromFirestore)
            .toList(growable: false),
      )
      .transform(
        StreamTransformer<List<ChatMessage>, List<ChatMessage>>.fromHandlers(
          handleError: (error, stackTrace, sink) {
            sink.add(const <ChatMessage>[]);
          },
        ),
      );
});

class ChatRepository {
  ChatRepository({
    required FirebaseFirestore firestore,
    required CloudMediaService cloudMediaService,
    required OneSignalService oneSignalService,
  })  : _firestore = firestore,
        _cloudMediaService = cloudMediaService,
        _oneSignalService = oneSignalService;

  final FirebaseFirestore _firestore;
  final CloudMediaService _cloudMediaService;
  final OneSignalService _oneSignalService;

  CollectionReference<Map<String, dynamic>> get _messages =>
      _firestore.collection('messages');

  Future<void> sendTextMessage({
    required String senderId,
    required String senderName,
    required String text,
    required String? partnerUid,
    required bool sendPush,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    await _messages.add(<String, dynamic>{
      'senderId': senderId,
      'text': trimmed,
      'type': 'text',
      'mediaUrl': null,
      'isRead': false,
      'readAt': null,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (sendPush) {
      await _oneSignalService.sendNotificationToPartner(
        partnerUid: partnerUid,
        title: senderName,
        body: trimmed,
        adminNotificationsEnabled: true,
      );
    }
  }

  Future<void> sendImageMessage({
    required String senderId,
    required String senderName,
    required File file,
    required String? partnerUid,
    required bool sendPush,
  }) async {
    final uploaded = await _cloudMediaService.uploadFile(
      file: file,
      isVideo: false,
    );

    await _messages.add(<String, dynamic>{
      'senderId': senderId,
      'text': 'Sent a photo',
      'type': 'image',
      'mediaUrl': uploaded.url,
      'isRead': false,
      'readAt': null,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (sendPush) {
      await _oneSignalService.sendNotificationToPartner(
        partnerUid: partnerUid,
        title: senderName,
        body: 'Sent you a photo ❤️',
        adminNotificationsEnabled: true,
      );
    }
  }

  Future<void> markMessagesAsRead({
    required List<ChatMessage> messages,
    required String myUid,
  }) async {
    final unreadFromPartner = messages
        .where((m) => m.senderId != myUid && !m.isRead)
        .toList(growable: false);
    if (unreadFromPartner.isEmpty) return;

    final batch = _firestore.batch();
    for (final msg in unreadFromPartner) {
      batch.update(_messages.doc(msg.id), <String, dynamic>{
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> deleteOwnMessage(String messageId) async {
    await _messages.doc(messageId).delete();
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(
    firestore: ref.watch(firestoreProvider),
    cloudMediaService: ref.watch(cloudMediaServiceProvider),
    oneSignalService: ref.watch(oneSignalServiceProvider),
  );
});
