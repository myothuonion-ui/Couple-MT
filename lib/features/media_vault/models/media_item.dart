import 'package:cloud_firestore/cloud_firestore.dart';

class MediaItem {
  const MediaItem({
    required this.id,
    required this.url,
    required this.type,
    required this.uploadedBy,
    required this.createdAt,
    this.thumbnailUrl,
    this.caption,
  });

  factory MediaItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final createdRaw = data['createdAt'];

    return MediaItem(
      id: doc.id,
      url: data['url'] as String? ?? '',
      thumbnailUrl: data['thumbnailUrl'] as String?,
      type: data['type'] as String? ?? 'photo',
      caption: data['caption'] as String?,
      uploadedBy: data['uploadedBy'] as String? ?? '',
      createdAt: createdRaw is Timestamp ? createdRaw.toDate() : DateTime.now(),
    );
  }

  final String id;
  final String url;
  final String? thumbnailUrl;
  final String type; // 'photo' | 'video'
  final String? caption;
  final String uploadedBy;
  final DateTime createdAt;

  bool get isVideo => type == 'video';
}
