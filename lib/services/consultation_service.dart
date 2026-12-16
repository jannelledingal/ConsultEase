import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/consultation.dart';
import 'availability_service.dart';

class ScheduleException implements Exception {
  final String message;
  const ScheduleException(this.message);

  @override
  String toString() => message;
}

/// Spark-plan implementation: no callable Cloud Functions are required.
/// Conflict checking is a best-effort client-side check, NOT an atomic lock.
class ConsultationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _consultations =>
      _db.collection('consultations');

  static const List<String> consultationTypes = [
    'General',
    'Academic Advising',
    'Project Consultation',
    'Thesis Consultation',
    'Grade Consultation',
    'Other',
  ];

  static const int maxGroupStudents = 5;

  String get _facultyId {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) {
      throw const ScheduleException(
        'Sign in with a verified Faculty account first.',
      );
    }
    return user.uid;
  }

  void _checkDetails(Consultation item) {
    if (item.title.trim().length < 3 || item.title.trim().length > 100) {
      throw const ScheduleException('Title must contain 3–100 characters.');
    }
    if (item.notes.trim().length > 500) {
      throw const ScheduleException('Notes cannot exceed 500 characters.');
    }
    if (!consultationTypes.contains(item.consultationType)) {
      throw const ScheduleException('Invalid consultation type.');
    }
    if (![30, 45, 60].contains(item.durationMinutes)) {
      throw const ScheduleException('Select a 30, 45, or 60 minute duration.');
    }
    if (item.studentId.isEmpty || item.studentName.trim().isEmpty) {
      throw const ScheduleException('Select a valid student.');
    }
    if (!['confirmed', 'completed'].contains(item.status)) {
      throw const ScheduleException('Invalid consultation status.');
    }
    if (item.isBackendBooking) {
      throw const ScheduleException(
        'This record belongs to the inactive Cloud Functions booking system.',
      );
    }
  }

  Future<void> validateSchedule(Consultation item) async {
    if (item.facultyId != _facultyId) {
      throw const ScheduleException(
        'You cannot manage another Faculty account.',
      );
    }
    _checkDetails(item);
    if (item.status != 'confirmed') return;

    if (!item.scheduledAt.isAfter(DateTime.now())) {
      throw const ScheduleException('Choose a future consultation schedule.');
    }

    final availabilityDoc = await _db
        .collection('faculty_availability')
        .doc(item.facultyId)
        .get(const GetOptions(source: Source.server));
    final availabilityData = availabilityDoc.data();
    if (availabilityData == null) {
      throw const ScheduleException('Save Faculty Availability first.');
    }

    final availability = FacultyAvailability.fromMap(availabilityData);
    if (!availability.permits(item.scheduledAt, item.durationMinutes)) {
      throw const ScheduleException(
        'That time is outside your Faculty Availability.',
      );
    }

    final current = await _consultations
        .where('facultyId', isEqualTo: item.facultyId)
        .get(const GetOptions(source: Source.server));
    final start = item.scheduledAt;
    final end = start.add(Duration(minutes: item.durationMinutes));

    for (final doc in current.docs) {
      if (item.id.isNotEmpty && doc.id == item.id) continue;
      final data = doc.data();
      if (data['status'] != 'confirmed') continue;
      final existingGroup = data['groupId'] as String? ?? '';
      if (item.groupId.isNotEmpty && existingGroup == item.groupId) {
        continue;
      }
      final storedTime = data['scheduledAt'];
      if (storedTime is! Timestamp) continue;
      final previousStart = storedTime.toDate();
      final previousEnd = previousStart.add(
        Duration(minutes: data['durationMinutes'] as int? ?? 30),
      );
      if (start.isBefore(previousEnd) && previousStart.isBefore(end)) {
        throw const ScheduleException(
          'Schedule conflict: this Faculty already has a consultation then.',
        );
      }
    }
  }

  Future<void> _verifyStudents(List<Map<String, String>> students) async {
    if (students.isEmpty || students.length > maxGroupStudents) {
      throw const ScheduleException('Select 1 to 5 students.');
    }
    final ids = students.map((e) => e['id']?.trim() ?? '').toList();
    if (ids.any((id) => id.isEmpty) || ids.toSet().length != ids.length) {
      throw const ScheduleException('Student selection has duplicates.');
    }

    for (final student in students) {
      final id = student['id']!;
      final name = student['name']?.trim() ?? '';
      if (name.isEmpty) {
        throw const ScheduleException('A selected student has no name.');
      }
      final snap = await _db
          .collection('users')
          .doc(id)
          .get(const GetOptions(source: Source.server));
      final data = snap.data();
      if (data == null || data['role'] != 'student' || data['name'] != name) {
        throw ScheduleException('Student "$name" could not be verified.');
      }
    }
  }

  Future<void> createGroup({
    required String title,
    required String consultationType,
    required List<Map<String, String>> students,
    required DateTime scheduledAt,
    required int durationMinutes,
    required String notes,
  }) async {
    await _verifyStudents(students);
    final groupId = students.length > 1 ? _consultations.doc().id : '';
    final first = students.first;
    final sample = Consultation(
      id: '',
      title: title.trim(),
      facultyId: _facultyId,
      studentId: first['id']!,
      studentName: first['name']!,
      scheduledAt: scheduledAt,
      durationMinutes: durationMinutes,
      notes: notes.trim(),
      status: 'confirmed',
      consultationType: consultationType,
      groupId: groupId,
    );
    await validateSchedule(sample);

    // Atomic group creation (all records or none), but NOT atomic conflict prevention.
    final batch = _db.batch();
    for (final student in students) {
      final record = sample.copyWith(
        studentId: student['id'],
        studentName: student['name'],
      );
      batch.set(_consultations.doc(), {
        ...record.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> create(Consultation item) async {
    if (item.isGroup || item.status != 'confirmed') {
      throw const ScheduleException('Use createGroup for new appointments.');
    }
    await _verifyStudents([
      {'id': item.studentId, 'name': item.studentName},
    ]);
    await validateSchedule(item);
    await _consultations.add({
      ...item.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Consultation>> watchConsultations({
    required String userId,
    required String role,
  }) {
    final query = role == 'faculty'
        ? _consultations.where('facultyId', isEqualTo: userId)
        : _consultations.where('studentId', isEqualTo: userId);
    return query.snapshots().map((snapshot) {
      final items = snapshot.docs.map(Consultation.fromDocument).toList();
      items.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      return items;
    });
  }

  Future<void> update(Consultation item) async {
    if (item.id.isEmpty || item.isGroup) {
      throw const ScheduleException(
        'Use group editing for group appointments.',
      );
    }
    if (item.facultyId != _facultyId) {
      throw const ScheduleException('Not your consultation.');
    }
    _checkDetails(item);
    final reference = _consultations.doc(item.id);
    final snap = await reference.get(const GetOptions(source: Source.server));
    final old = snap.data();
    if (old == null) {
      throw const ScheduleException('Consultation no longer exists.');
    }
    if (old['facultyId'] != item.facultyId ||
        (old['groupId'] as String? ?? '').isNotEmpty ||
        (old['bookingId'] as String? ?? '').isNotEmpty ||
        old['studentId'] != item.studentId ||
        old['studentName'] != item.studentName) {
      throw const ScheduleException('This consultation cannot be edited here.');
    }
    final oldTime = old['scheduledAt'];
    if (oldTime is! Timestamp ||
        oldTime.toDate() != item.scheduledAt ||
        old['durationMinutes'] != item.durationMinutes) {
      throw const ScheduleException(
        'Existing appointments cannot be rescheduled in Spark mode.',
      );
    }
    if (item.status == 'completed' &&
        item.scheduledAt.isAfter(DateTime.now())) {
      throw const ScheduleException(
        'Future consultations cannot be completed.',
      );
    }
    if (item.status == 'confirmed' &&
        !item.scheduledAt.isAfter(DateTime.now())) {
      throw const ScheduleException(
        'A past consultation cannot remain confirmed after editing.',
      );
    }

    await reference.update({
      'title': item.title.trim(),
      'notes': item.notes.trim(),
      'status': item.status,
      'consultationType': item.consultationType,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _groupDocs(
    String groupId,
  ) async {
    if (groupId.isEmpty) {
      throw const ScheduleException('Missing group ID.');
    }
    final snapshot = await _consultations
        .where('facultyId', isEqualTo: _facultyId)
        .get(const GetOptions(source: Source.server));
    final docs = snapshot.docs
        .where((doc) => doc.data()['groupId'] == groupId)
        .toList();
    if (docs.length < 2 || docs.length > maxGroupStudents) {
      throw const ScheduleException('Group has missing or invalid members.');
    }
    final first = docs.first.data();
    final seenStudents = <String>{};
    for (final doc in docs) {
      final data = doc.data();
      final studentId = data['studentId'] as String?;
      if (studentId == null || !seenStudents.add(studentId)) {
        throw const ScheduleException('Group contains duplicate students.');
      }
      if ((data['bookingId'] as String? ?? '').isNotEmpty) {
        throw const ScheduleException(
          'Backend-managed group cannot be modified here.',
        );
      }
      final t1 = data['scheduledAt'];
      final t2 = first['scheduledAt'];
      if (t1 is! Timestamp ||
          t2 is! Timestamp ||
          t1.millisecondsSinceEpoch != t2.millisecondsSinceEpoch ||
          data['title'] != first['title'] ||
          data['status'] != first['status'] ||
          data['notes'] != first['notes'] ||
          data['durationMinutes'] != first['durationMinutes'] ||
          (data['consultationType'] ?? 'General') !=
              (first['consultationType'] ?? 'General')) {
        throw const ScheduleException('Group records are inconsistent.');
      }
    }
    return docs;
  }

  Future<void> updateGroup(Consultation item) async {
    if (!item.isGroup || item.facultyId != _facultyId) {
      throw const ScheduleException('Invalid group consultation.');
    }
    _checkDetails(item);
    final docs = await _groupDocs(item.groupId);
    final selected = docs.where((doc) => doc.id == item.id).toList();
    if (selected.length != 1 ||
        selected.first.data()['studentId'] != item.studentId ||
        selected.first.data()['studentName'] != item.studentName) {
      throw const ScheduleException('Selected record is not in this group.');
    }
    final saved = selected.first.data();
    final oldTime = saved['scheduledAt'];
    if (oldTime is! Timestamp ||
        oldTime.toDate() != item.scheduledAt ||
        saved['durationMinutes'] != item.durationMinutes) {
      throw const ScheduleException(
        'Existing groups cannot be rescheduled in Spark mode.',
      );
    }
    if (item.status == 'completed' &&
        item.scheduledAt.isAfter(DateTime.now())) {
      throw const ScheduleException(
        'Future group consultations cannot be completed.',
      );
    }
    if (item.status == 'confirmed' &&
        !item.scheduledAt.isAfter(DateTime.now())) {
      throw const ScheduleException(
        'A past group cannot remain confirmed after editing.',
      );
    }
    final batch = _db.batch();
    for (final doc in docs) {
      batch.update(doc.reference, {
        'title': item.title.trim(),
        'notes': item.notes.trim(),
        'status': item.status,
        'consultationType': item.consultationType,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> delete(String id) async {
    final snap = await _consultations
        .doc(id)
        .get(const GetOptions(source: Source.server));
    final data = snap.data();
    if (data == null ||
        data['facultyId'] != _facultyId ||
        (data['groupId'] as String? ?? '').isNotEmpty ||
        (data['bookingId'] as String? ?? '').isNotEmpty) {
      throw const ScheduleException(
        'This consultation cannot be deleted here.',
      );
    }
    await snap.reference.delete();
  }

  Future<void> deleteGroup(String groupId) async {
    final docs = await _groupDocs(groupId);
    final batch = _db.batch();
    for (final doc in docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchStudents() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'student')
        .limit(100)
        .snapshots();
  }
}
