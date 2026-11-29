import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.mediaUrl,
    this.readAt,
  });

  factory ChatMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final createdRaw = data['createdAt'];
    final readRaw = data['readAt'];

    return ChatMessage(
      id: doc.id,
      senderId: data['senderId'] as String? ?? '',
      text: data['text'] as String? ?? '',
      type: data['type'] as String? ?? 'text',
      mediaUrl: data['mediaUrl'] as String?,
      isRead: data['isRead'] as bool? ?? false,
      createdAt: createdRaw is Timestamp ? createdRaw.toDate() : DateTime.now(),
      readAt: readRaw is Timestamp ? readRaw.toDate() : null,
    );
  }

  final String id;
  final String senderId;
  final String text;
  final String type;
  final String? mediaUrl;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;
}
