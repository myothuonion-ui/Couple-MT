import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:couple_mt/app.dart';
import 'package:couple_mt/core/providers/theme_provider.dart';
import 'package:couple_mt/core/services/onesignal_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android 15/16 Edge-to-Edge compatibility
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Uses native android/app/google-services.json (kept out of git via .gitignore)
  await Firebase.initializeApp();

  // Enable offline-first Firestore persistence for notes & chat caching
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Initialize OneSignal if ONESIGNAL_APP_ID is supplied via --dart-define-from-file=.env
  OneSignalService().initialize();

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const CoupleApp(),
    ),
  );
}
