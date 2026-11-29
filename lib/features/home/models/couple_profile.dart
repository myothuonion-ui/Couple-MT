import 'package:cloud_firestore/cloud_firestore.dart';

class CoupleProfile {
  const CoupleProfile({
    required this.anniversaryDate,
    required this.coupleName,
    this.coverPhotoUrl,
    this.updatedAt,
  });

  factory CoupleProfile.defaults() {
    final now = DateTime.now();
    return CoupleProfile(
      anniversaryDate: DateTime(now.year, now.month, now.day),
      coupleName: 'Our Story',
    );
  }

  factory CoupleProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (!doc.exists || data == null) {
      return CoupleProfile.defaults();
    }

    final rawDate = data['anniversaryDate'];
    final date = rawDate is Timestamp
        ? rawDate.toDate()
        : DateTime.now();

    final rawUpdated = data['updatedAt'];
    return CoupleProfile(
      anniversaryDate: DateTime(date.year, date.month, date.day),
      coupleName: (data['coupleName'] as String?)?.trim().isNotEmpty == true
          ? (data['coupleName'] as String).trim()
          : 'Our Story',
      coverPhotoUrl: data['coverPhotoUrl'] as String?,
      updatedAt: rawUpdated is Timestamp ? rawUpdated.toDate() : null,
    );
  }

  final DateTime anniversaryDate;
  final String coupleName;
  final String? coverPhotoUrl;
  final DateTime? updatedAt;

  int get totalDaysTogether {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(
      anniversaryDate.year,
      anniversaryDate.month,
      anniversaryDate.day,
    );
    final diff = today.difference(start).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  int get nextHundredMilestone => ((totalDaysTogether ~/ 100) + 1) * 100;

  int get daysUntilNextHundred => nextHundredMilestone - totalDaysTogether;

  int get nextYearNumber {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var years = today.year - anniversaryDate.year;
    final thisYearAnniv = _safeDate(today.year, anniversaryDate.month, anniversaryDate.day);
    if (!thisYearAnniv.isAfter(today)) {
      years += 1;
    }
    return years < 1 ? 1 : years;
  }

  int get daysUntilNextAnniversary {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var nextAnniv = _safeDate(today.year, anniversaryDate.month, anniversaryDate.day);
    if (!nextAnniv.isAfter(today)) {
      nextAnniv = _safeDate(today.year + 1, anniversaryDate.month, anniversaryDate.day);
    }
    return nextAnniv.difference(today).inDays;
  }

  String formattedYearMonthDay() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(
      anniversaryDate.year,
      anniversaryDate.month,
      anniversaryDate.day,
    );
    if (today.isBefore(start)) return '0y 0m 1d';

    int years = today.year - start.year;
    int months = today.month - start.month;
    int days = today.day - start.day;

    if (days < 0) {
      final prevMonth = DateTime(today.year, today.month, 0);
      days += prevMonth.day;
      months -= 1;
    }
    if (months < 0) {
      months += 12;
      years -= 1;
    }
    return '${years}y ${months}m ${days + 1}d';
  }

  static DateTime _safeDate(int year, int month, int day) {
    final lastDayOfMonth = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDayOfMonth ? lastDayOfMonth : day);
  }
}
