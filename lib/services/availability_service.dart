import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FacultyAvailability {
  final List<int> weekdays;
  final int startMinutes;
  final int endMinutes;

  const FacultyAvailability({
    required this.weekdays,
    required this.startMinutes,
    required this.endMinutes,
  });

  factory FacultyAvailability.fromMap(Map<String, dynamic> data) {
    return FacultyAvailability(
      weekdays: List<int>.from(data['weekdays'] as List<dynamic>),
      startMinutes: data['startMinutes'] as int,
      endMinutes: data['endMinutes'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'weekdays': weekdays.toList()..sort(),
      'startMinutes': startMinutes,
      'endMinutes': endMinutes,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  bool get isValid {
    return weekdays.isNotEmpty &&
        weekdays.toSet().length == weekdays.length &&
        weekdays.every((day) => day >= 1 && day <= 7) &&
        startMinutes >= 0 &&
        endMinutes <= 1440 &&
        startMinutes < endMinutes;
  }

  bool permits(DateTime start, int durationMinutes) {
    final begin = start.hour * 60 + start.minute;

    return weekdays.contains(start.weekday) &&
        begin >= startMinutes &&
        begin + durationMinutes <= endMinutes;
  }
}

class AvailabilityService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _facultyId {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || !user.emailVerified) {
      throw StateError('Sign in with a verified faculty account.');
    }

    return user.uid;
  }

  Stream<FacultyAvailability?> watchMine() {
    return _db
        .collection('faculty_availability')
        .doc(_facultyId)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();

          if (data == null) return null;

          return FacultyAvailability.fromMap(data);
        });
  }

  Future<void> save(FacultyAvailability availability) async {
    if (!availability.isValid) {
      throw ArgumentError('Select valid days and a time range.');
    }

    await _db
        .collection('faculty_availability')
        .doc(_facultyId)
        .set(availability.toMap());
  }
}
