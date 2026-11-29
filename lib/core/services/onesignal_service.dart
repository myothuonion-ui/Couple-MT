import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:onesignal_flutter/onesignal_flutter.dart';

import 'package:couple_mt/core/config/env_config.dart';

class OneSignalService {
  OneSignalService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static bool _initialized = false;

  void initialize() {
    if (_initialized || EnvConfig.oneSignalAppId.isEmpty) return;
    OneSignal.initialize(EnvConfig.oneSignalAppId);
    _initialized = true;
  }

  Future<void> loginUser(String uid) async {
    if (EnvConfig.oneSignalAppId.isEmpty || uid.isEmpty) return;
    initialize();
    try {
      await OneSignal.login(uid);
    } catch (_) {
      // Non-fatal if OneSignal SDK cannot bind while offline.
    }
  }

  Future<void> logoutUser() async {
    if (EnvConfig.oneSignalAppId.isEmpty) return;
    try {
      await OneSignal.logout();
    } catch (_) {
      // Ignore cleanup failures.
    }
  }

  Future<void> sendNotificationToPartner({
    required String? partnerUid,
    required String title,
    required String body,
    required bool adminNotificationsEnabled,
  }) async {
    if (!adminNotificationsEnabled ||
        !EnvConfig.isOneSignalConfigured ||
        partnerUid == null ||
        partnerUid.isEmpty) {
      return;
    }

    try {
      await _client
          .post(
            Uri.parse('https://api.onesignal.com/notifications'),
            headers: <String, String>{
              'Authorization': 'Key ${EnvConfig.oneSignalRestApiKey}',
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: jsonEncode(<String, dynamic>{
              'app_id': EnvConfig.oneSignalAppId,
              'include_aliases': <String, dynamic>{
                'external_id': <String>[partnerUid],
              },
              'target_channel': 'push',
              'headings': <String, String>{'en': title},
              'contents': <String, String>{'en': body},
            }),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // Never block chat/notes/mood actions if push delivery fails.
    }
  }
}

final oneSignalServiceProvider = Provider<OneSignalService>((ref) {
  return OneSignalService();
});
