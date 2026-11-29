import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:couple_mt/core/models/app_user.dart';
import 'package:couple_mt/core/models/media_access_settings.dart';
import 'package:couple_mt/core/services/onesignal_service.dart';
import 'package:couple_mt/features/auth/services/auth_service.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final googleSignInProvider = Provider<GoogleSignIn>((ref) {
  return GoogleSignIn();
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    auth: ref.watch(firebaseAuthProvider),
    firestore: ref.watch(firestoreProvider),
    googleSignIn: ref.watch(googleSignInProvider),
    oneSignalService: ref.watch(oneSignalServiceProvider),
  );
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

/// Streams the signed-in user's whitelisted Firestore profile (`users/{uid}`).
/// Emits `null` if the user is not signed in, not whitelisted, or denied by rules.
final currentAppUserProvider = StreamProvider<AppUser?>((ref) {
  final firebaseUser = ref.watch(authStateProvider).valueOrNull;
  if (firebaseUser == null) {
    return Stream<AppUser?>.value(null);
  }

  final firestore = ref.watch(firestoreProvider);
  final oneSignal = ref.watch(oneSignalServiceProvider);

  return firestore
      .collection('users')
      .doc(firebaseUser.uid)
      .snapshots()
      .map((doc) {
        final appUser = AppUser.fromFirestore(doc);
        if (appUser != null) {
          unawaited(oneSignal.loginUser(appUser.uid));
        }
        return appUser;
      })
      .transform(
        StreamTransformer<AppUser?, AppUser?>.fromHandlers(
          handleError: (error, stackTrace, sink) {
            sink.add(null);
          },
        ),
      );
});

/// Streams the partner's Firestore profile (`users/{partnerUid}`) when configured.
final partnerUserProvider = StreamProvider<AppUser?>((ref) {
  final currentUser = ref.watch(currentAppUserProvider).valueOrNull;
  final partnerUid = currentUser?.partnerUid;
  if (currentUser == null || partnerUid == null || partnerUid.isEmpty) {
    return Stream<AppUser?>.value(null);
  }

  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('users')
      .doc(partnerUid)
      .snapshots()
      .map(AppUser.fromFirestore)
      .transform(
        StreamTransformer<AppUser?, AppUser?>.fromHandlers(
          handleError: (error, stackTrace, sink) {
            sink.add(null);
          },
        ),
      );
});

/// Real-time stream of Admin remote switches (`app_settings/media_access`).
/// Only subscribes when an authorized couple user is signed in.
final mediaAccessProvider = StreamProvider<MediaAccessSettings>((ref) {
  final currentUser = ref.watch(currentAppUserProvider).valueOrNull;
  if (currentUser == null) {
    return Stream<MediaAccessSettings>.value(
      const MediaAccessSettings.locked(),
    );
  }

  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('app_settings')
      .doc('media_access')
      .snapshots()
      .map(MediaAccessSettings.fromFirestore)
      .transform(
        StreamTransformer<MediaAccessSettings, MediaAccessSettings>.fromHandlers(
          handleError: (error, stackTrace, sink) {
            sink.add(const MediaAccessSettings.locked());
          },
        ),
      );
});
