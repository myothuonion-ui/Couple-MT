import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:couple_mt/core/models/app_user.dart';
import 'package:couple_mt/core/services/onesignal_service.dart';

class AuthCancelledException implements Exception {
  const AuthCancelledException();
}

class UnauthorizedUserException implements Exception {
  const UnauthorizedUserException({this.email});

  final String? email;
}

class AuthService {
  AuthService({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required GoogleSignIn googleSignIn,
    required OneSignalService oneSignalService,
  })  : _auth = auth,
        _firestore = firestore,
        _googleSignIn = googleSignIn,
        _oneSignalService = oneSignalService;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;
  final OneSignalService _oneSignalService;

  Future<AppUser> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      throw const AuthCancelledException();
    }

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _auth.signInWithCredential(credential);
    final firebaseUser = userCredential.user;
    if (firebaseUser == null) {
      await signOut();
      throw const UnauthorizedUserException();
    }

    try {
      final doc =
          await _firestore.collection('users').doc(firebaseUser.uid).get();
      final appUser = AppUser.fromFirestore(doc);
      if (appUser == null) {
        await signOut();
        throw UnauthorizedUserException(email: firebaseUser.email);
      }
      await _oneSignalService.loginUser(appUser.uid);
      return appUser;
    } on FirebaseException {
      await signOut();
      throw UnauthorizedUserException(email: firebaseUser.email);
    }
  }

  Future<void> signOut() async {
    await _oneSignalService.logoutUser();
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Ignore GoogleSignIn cleanup errors so FirebaseAuth always signs out.
    }
    await _auth.signOut();
  }
}
