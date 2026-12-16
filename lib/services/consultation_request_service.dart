import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ConsultationRequestService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const List<String> consultationTypes = [
    'General',
    'Academic Advising',
    'Project Consultation',
    'Thesis Consultation',
    'Grade Consultation',
    'Other',
  ];

  static ({String title, String reason}) validateRequestInput({
    required String facultyId,
    required String title,
    required String type,
    required DateTime preferredAt,
    required int duration,
    required String reason,
    required DateTime now,
  }) {
    final cleanTitle = title.trim();
    final cleanReason = reason.trim();

    if (facultyId.isEmpty) {
      throw StateError('Select a Faculty member.');
    }
    if (cleanTitle.length < 3 || cleanTitle.length > 100) {
      throw StateError('Title must contain 3–100 characters.');
    }
    if (!consultationTypes.contains(type)) {
      throw StateError('Invalid consultation type.');
    }
    if (![30, 45, 60].contains(duration)) {
      throw StateError('Invalid duration.');
    }
    if (!preferredAt.isAfter(now)) {
      throw StateError('Choose a future date and time.');
    }
    if (cleanReason.length < 5 || cleanReason.length > 500) {
      throw StateError('Reason must contain 5–500 characters.');
    }

    return (title: cleanTitle, reason: cleanReason);
  }

  static bool isStudentProfile(Map<String, dynamic>? profile) {
    return profile != null && profile['role'] == 'student';
  }

  static bool canFacultyDecide({
    required Map<String, dynamic> request,
    required String uid,
    required String decision,
  }) {
    return request['facultyId'] == uid &&
        request['status'] == 'pending' &&
        (decision == 'approved' || decision == 'declined');
  }

  static bool canStudentCancel({
    required Map<String, dynamic> request,
    required String uid,
  }) {
    return request['studentId'] == uid && request['status'] == 'pending';
  }

  User get currentUser {
    final user = _auth.currentUser;

    if (user == null || !user.emailVerified) {
      throw StateError('Sign in with a verified account.');
    }

    return user;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> facultyList() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'faculty')
        .limit(100)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> requests(String role) {
    final uid = currentUser.uid;

    if (role != 'student' && role != 'faculty') {
      throw StateError('Invalid role.');
    }

    return _db
        .collection('consultation_requests')
        .where(role == 'faculty' ? 'facultyId' : 'studentId', isEqualTo: uid)
        .snapshots();
  }

  Future<void> createRequest({
    required String facultyId,
    required String title,
    required String type,
    required DateTime preferredAt,
    required int duration,
    required String reason,
  }) async {
    final user = currentUser;
    final validated = validateRequestInput(
      facultyId: facultyId,
      title: title,
      type: type,
      preferredAt: preferredAt,
      duration: duration,
      reason: reason,
      now: DateTime.now(),
    );

    final studentDoc = await _db.collection('users').doc(user.uid).get();

    final facultyDoc = await _db.collection('users').doc(facultyId).get();

    final student = studentDoc.data();
    final faculty = facultyDoc.data();

    if (student == null || !isStudentProfile(student)) {
      throw StateError('Only students can submit requests.');
    }

    if (faculty == null || faculty['role'] != 'faculty') {
      throw StateError('Invalid Faculty account.');
    }

    final studentName = student['name'];
    final facultyName = faculty['name'];

    if (studentName is! String ||
        studentName.trim().isEmpty ||
        facultyName is! String ||
        facultyName.trim().isEmpty) {
      throw StateError('Incomplete account profile.');
    }

    await _db.collection('consultation_requests').add({
      'studentId': user.uid,
      'studentName': studentName,
      'facultyId': facultyId,
      'facultyName': facultyName,
      'title': validated.title,
      'consultationType': type,
      'preferredAt': Timestamp.fromDate(preferredAt),
      'durationMinutes': duration,
      'reason': validated.reason,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> decide({
    required String requestId,
    required String decision,
  }) async {
    if (decision != 'approved' && decision != 'declined') {
      throw StateError('Invalid decision.');
    }

    final uid = currentUser.uid;
    final ref = _db.collection('consultation_requests').doc(requestId);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        throw StateError('Request not found.');
      }

      final data = snapshot.data()!;

      if (data['facultyId'] != uid) {
        throw StateError('Not your assigned request.');
      }

      if (!canFacultyDecide(request: data, uid: uid, decision: decision)) {
        throw StateError('Request already processed.');
      }

      transaction.update(ref, {
        'status': decision,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> cancel(String requestId) async {
    final uid = currentUser.uid;

    final ref = _db.collection('consultation_requests').doc(requestId);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        throw StateError('Request not found.');
      }

      final data = snapshot.data()!;

      if (data['studentId'] != uid) {
        throw StateError('Not your request.');
      }

      if (!canStudentCancel(request: data, uid: uid)) {
        throw StateError('Only pending requests can be cancelled.');
      }

      transaction.update(ref, {
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
