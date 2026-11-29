import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:couple_mt/core/services/onesignal_service.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/notes/models/couple_note.dart';

final notesProvider = StreamProvider<List<CoupleNote>>((ref) {
  final currentUser = ref.watch(currentAppUserProvider).valueOrNull;
  if (currentUser == null) {
    return Stream<List<CoupleNote>>.value(const <CoupleNote>[]);
  }

  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('notes')
      .snapshots(includeMetadataChanges: true)
      .map((snapshot) {
        final notes = snapshot.docs
            .map(CoupleNote.fromFirestore)
            .toList(growable: true);
        notes.sort((a, b) {
          if (a.isPinned != b.isPinned) {
            return a.isPinned ? -1 : 1;
          }
          return b.updatedAt.compareTo(a.updatedAt);
        });
        return notes;
      })
      .transform(
        StreamTransformer<List<CoupleNote>, List<CoupleNote>>.fromHandlers(
          handleError: (error, stackTrace, sink) {
            sink.add(const <CoupleNote>[]);
          },
        ),
      );
});

class NotesRepository {
  NotesRepository({
    required FirebaseFirestore firestore,
    required OneSignalService oneSignalService,
  })  : _firestore = firestore,
        _oneSignalService = oneSignalService;

  final FirebaseFirestore _firestore;
  final OneSignalService _oneSignalService;

  CollectionReference<Map<String, dynamic>> get _notes =>
      _firestore.collection('notes');

  Future<void> saveNote({
    String? noteId,
    required String title,
    required String content,
    required String type,
    required List<ChecklistItem> checklistItems,
    required bool isPinned,
    required int colorHex,
    required String createdBy,
    required String senderName,
    required String? partnerUid,
    required bool sendPush,
  }) async {
    final payload = <String, dynamic>{
      'title': title.trim(),
      'content': content.trim(),
      'type': type,
      'checklistItems': checklistItems.map((e) => e.toMap()).toList(),
      'isPinned': isPinned,
      'colorHex': colorHex,
      'createdBy': createdBy,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (noteId == null) {
      await _notes.add(payload);
    } else {
      await _notes.doc(noteId).set(payload, SetOptions(merge: true));
    }

    if (sendPush) {
      await _oneSignalService.sendNotificationToPartner(
        partnerUid: partnerUid,
        title: '$senderName ${noteId == null ? "added" : "updated"} a note',
        body: title.trim().isNotEmpty ? title.trim() : 'Shared memory updated',
        adminNotificationsEnabled: true,
      );
    }
  }

  Future<void> togglePin(CoupleNote note) async {
    await _notes.doc(note.id).set(
      <String, dynamic>{
        'isPinned': !note.isPinned,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> toggleChecklistItem(CoupleNote note, String itemId) async {
    final updated = note.checklistItems.map((item) {
      if (item.id == itemId) {
        return item.copyWith(done: !item.done);
      }
      return item;
    }).toList();

    await _notes.doc(note.id).set(
      <String, dynamic>{
        'checklistItems': updated.map((e) => e.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> deleteNote(String noteId) async {
    await _notes.doc(noteId).delete();
  }
}

final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  return NotesRepository(
    firestore: ref.watch(firestoreProvider),
    oneSignalService: ref.watch(oneSignalServiceProvider),
  );
});
