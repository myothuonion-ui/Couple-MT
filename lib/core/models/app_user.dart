import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { admin, partner }

/// Authorized user profile stored in Firestore `users/{uid}`.
class AppUser {
  const AppUser({
    required this.uid,
    required this.role,
    required this.displayName,
    this.email,
    this.avatarUrl,
    this.moodText,
    this.moodEmoji,
    this.moodUpdatedAt,
    this.partnerUid,
  });

  final String uid;
  final UserRole role;
  final String displayName;
  final String? email;
  final String? avatarUrl;
  final String? moodText;
  final String? moodEmoji;
  final DateTime? moodUpdatedAt;
  final String? partnerUid;

  bool get isAdmin => role == UserRole.admin;

  /// Returns `null` if the document does not exist or has an unrecognized role,
  /// preventing unauthorized accounts from gaining access.
  static AppUser? fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists) return null;
    final data = doc.data();
    if (data == null) return null;

    final rawRole = data['role'] as String?;
    final UserRole? parsedRole = switch (rawRole) {
      'admin' => UserRole.admin,
      'partner' => UserRole.partner,
      _ => null,
    };
    if (parsedRole == null) return null;

    final timestamp = data['moodUpdatedAt'];
    return AppUser(
      uid: doc.id,
      role: parsedRole,
      displayName: (data['displayName'] as String?)?.trim().isNotEmpty == true
          ? (data['displayName'] as String).trim()
          : 'Partner',
      email: data['email'] as String?,
      avatarUrl: data['avatarUrl'] as String?,
      moodText: data['moodText'] as String?,
      moodEmoji: data['moodEmoji'] as String?,
      moodUpdatedAt: timestamp is Timestamp ? timestamp.toDate() : null,
      partnerUid: data['partnerUid'] as String?,
    );
  }
}
