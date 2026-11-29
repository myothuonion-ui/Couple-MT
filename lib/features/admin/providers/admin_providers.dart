import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:couple_mt/features/auth/providers/auth_providers.dart';

class AdminRepository {
  AdminRepository(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get _mediaAccessDoc =>
      _firestore.collection('app_settings').doc('media_access');

  Future<void> updateToggle({
    required String field,
    required bool value,
    required String adminUid,
  }) async {
    await _mediaAccessDoc.set(
      <String, dynamic>{
        field: value,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': adminUid,
      },
      SetOptions(merge: true),
    );
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(firestoreProvider));
});
