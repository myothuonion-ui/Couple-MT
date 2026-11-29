import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'package:couple_mt/core/services/permission_service.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/location/models/user_location.dart';

final myLocationDocProvider = StreamProvider<UserLocation?>((ref) {
  final me = ref.watch(currentAppUserProvider).valueOrNull;
  if (me == null) return Stream<UserLocation?>.value(null);

  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('locations')
      .doc(me.uid)
      .snapshots()
      .map<UserLocation?>(UserLocation.fromFirestore)
      .transform(
        StreamTransformer<UserLocation?, UserLocation?>.fromHandlers(
          handleError: (_, __, sink) => sink.add(null),
        ),
      );
});

final partnerLocationDocProvider = StreamProvider<UserLocation?>((ref) {
  final me = ref.watch(currentAppUserProvider).valueOrNull;
  final partnerUid = me?.partnerUid;
  if (me == null || partnerUid == null || partnerUid.isEmpty) {
    return Stream<UserLocation?>.value(null);
  }

  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('locations')
      .doc(partnerUid)
      .snapshots()
      .map<UserLocation?>(UserLocation.fromFirestore)
      .transform(
        StreamTransformer<UserLocation?, UserLocation?>.fromHandlers(
          handleError: (_, __, sink) => sink.add(null),
        ),
      );
});

class LocationTrackerController extends StateNotifier<bool> {
  LocationTrackerController(this._ref) : super(false);

  final Ref _ref;
  final Battery _battery = Battery();
  StreamSubscription<Position>? _positionSub;
  DateTime? _lastWriteTime;

  static const _throttleDuration = Duration(minutes: 2);

  Future<String?> setSharingEnabled(bool enabled) async {
    final me = _ref.read(currentAppUserProvider).valueOrNull;
    if (me == null) return 'Not signed in.';

    final firestore = _ref.read(firestoreProvider);
    final docRef = firestore.collection('locations').doc(me.uid);

    if (!enabled) {
      await _positionSub?.cancel();
      _positionSub = null;
      state = false;
      await docRef.set(
        <String, dynamic>{
          'isSharing': false,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      return null;
    }

    final mediaAccess = _ref.read(mediaAccessProvider).valueOrNull;
    if (mediaAccess == null || !mediaAccess.allowLocationSharing) {
      return 'Admin has disabled location sharing.';
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return 'Please enable device GPS / Location services.';
    }

    final perm = await _ref.read(permissionServiceProvider).requestLocation();
    if (!perm.isUsable) {
      return 'Location permission is required.';
    }

    state = true;
    await _writePositionNow(me.uid, highAccuracy: true);
    _startStream(me.uid);
    return null;
  }

  Future<String?> refreshNow() async {
    final me = _ref.read(currentAppUserProvider).valueOrNull;
    if (me == null) return 'Not signed in.';

    final mediaAccess = _ref.read(mediaAccessProvider).valueOrNull;
    if (mediaAccess == null || !mediaAccess.allowLocationSharing) {
      return 'Admin has disabled location sharing.';
    }

    final perm = await _ref.read(permissionServiceProvider).requestLocation();
    if (!perm.isUsable) {
      return 'Location permission is required.';
    }

    await _writePositionNow(me.uid, highAccuracy: true);
    return null;
  }

  void _startStream(String uid) {
    _positionSub?.cancel();
    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 50,
      ),
    ).listen((pos) {
      final now = DateTime.now();
      if (_lastWriteTime != null &&
          now.difference(_lastWriteTime!) < _throttleDuration) {
        return;
      }
      _lastWriteTime = now;
      _saveLocation(uid: uid, position: pos);
    });
  }

  Future<void> _writePositionNow(
    String uid, {
    required bool highAccuracy,
  }) async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy:
            highAccuracy ? LocationAccuracy.high : LocationAccuracy.medium,
      ),
    );
    _lastWriteTime = DateTime.now();
    await _saveLocation(uid: uid, position: pos);
  }

  Future<void> _saveLocation({
    required String uid,
    required Position position,
  }) async {
    int? batteryLevel;
    var isCharging = false;
    try {
      batteryLevel = await _battery.batteryLevel;
      final batteryState = await _battery.batteryState;
      isCharging = batteryState == BatteryState.charging ||
          batteryState == BatteryState.full;
    } catch (_) {
      // Battery telemetry optional on emulators.
    }

    await _ref.read(firestoreProvider).collection('locations').doc(uid).set(
      <String, dynamic>{
        'isSharing': true,
        'lat': position.latitude,
        'lng': position.longitude,
        'accuracy': position.accuracy,
        if (batteryLevel != null) 'batteryLevel': batteryLevel,
        'isCharging': isCharging,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }
}

final locationTrackerProvider =
    StateNotifierProvider<LocationTrackerController, bool>((ref) {
  return LocationTrackerController(ref);
});
