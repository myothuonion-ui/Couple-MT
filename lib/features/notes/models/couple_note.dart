import 'package:cloud_firestore/cloud_firestore.dart';

class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.text,
    required this.done,
  });

  factory ChecklistItem.fromMap(Map<String, dynamic> map) {
    return ChecklistItem(
      id: map['id'] as String? ?? '',
      text: map['text'] as String? ?? '',
      done: map['done'] as bool? ?? false,
    );
  }

  final String id;
  final String text;
  final bool done;

  ChecklistItem copyWith({bool? done, String? text}) {
    return ChecklistItem(
      id: id,
      text: text ?? this.text,
      done: done ?? this.done,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'text': text,
        'done': done,
      };
}

class CoupleNote {
  const CoupleNote({
    required this.id,
    required this.title,
    required this.content,
    required this.type,
    required this.checklistItems,
    required this.isPinned,
    required this.colorHex,
    required this.createdBy,
    required this.updatedAt,
    required this.hasPendingWrites,
  });

  factory CoupleNote.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final rawList = data['checklistItems'];
    final items = rawList is List
        ? rawList
            .whereType<Map>()
            .map((m) => ChecklistItem.fromMap(Map<String, dynamic>.from(m)))
            .toList(growable: false)
        : const <ChecklistItem>[];

    final rawUpdated = data['updatedAt'];
    return CoupleNote(
      id: doc.id,
      title: data['title'] as String? ?? '',
      content: data['content'] as String? ?? '',
      type: data['type'] as String? ?? 'note',
      checklistItems: items,
      isPinned: data['isPinned'] as bool? ?? false,
      colorHex: (data['colorHex'] as num?)?.toInt() ?? 0xFFF48FB1,
      createdBy: data['createdBy'] as String? ?? '',
      updatedAt: rawUpdated is Timestamp ? rawUpdated.toDate() : DateTime.now(),
      hasPendingWrites: doc.metadata.hasPendingWrites,
    );
  }

  final String id;
  final String title;
  final String content;
  final String type; // 'note' | 'checklist'
  final List<ChecklistItem> checklistItems;
  final bool isPinned;
  final int colorHex;
  final String createdBy;
  final DateTime updatedAt;
  final bool hasPendingWrites;
}
