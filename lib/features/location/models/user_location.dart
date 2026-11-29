import 'package:cloud_firestore/cloud_firestore.dart';

class UserLocation {
  const UserLocation({
    required this.uid,
    required this.isSharing,
    required this.lat,
    required this.lng,
    this.accuracy,
    this.batteryLevel,
    this.isCharging = false,
    this.updatedAt,
  });

  factory UserLocation.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (!doc.exists || data == null) {
      return UserLocation(
        uid: doc.id,
        isSharing: false,
        lat: 0,
        lng: 0,
      );
    }

    final rawUpdated = data['updatedAt'];
    return UserLocation(
      uid: doc.id,
      isSharing: data['isSharing'] as bool? ?? false,
      lat: (data['lat'] as num?)?.toDouble() ?? 0,
      lng: (data['lng'] as num?)?.toDouble() ?? 0,
      accuracy: (data['accuracy'] as num?)?.toDouble(),
      batteryLevel: (data['batteryLevel'] as num?)?.toInt(),
      isCharging: data['isCharging'] as bool? ?? false,
      updatedAt: rawUpdated is Timestamp ? rawUpdated.toDate() : null,
    );
  }

  final String uid;
  final bool isSharing;
  final double lat;
  final double lng;
  final double? accuracy;
  final int? batteryLevel;
  final bool isCharging;
  final DateTime? updatedAt;

  bool get hasCoordinates => lat != 0 || lng != 0;
}
