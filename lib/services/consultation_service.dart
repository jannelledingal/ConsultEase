
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/consultation.dart';

class ConsultationService {
  final FirebaseFirestore _db =
      FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>>
      get _collection =>
          _db.collection('consultations');

  // CREATE
  Future<void> create(
    Consultation consultation,
  ) async {
    await _collection.add({
      ...consultation.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // READ
  Stream<List<Consultation>> watchConsultations({
    required String userId,
    required String role,
  }) {
    final query = role == 'faculty'
        ? _collection.where(
            'facultyId',
            isEqualTo: userId,
          )
        : _collection.where(
            'studentId',
            isEqualTo: userId,
          );

    return query.snapshots().map((snapshot) {
      final consultations = snapshot.docs
          .map(Consultation.fromDocument)
          .toList();

      consultations.sort(
        (a, b) => a.scheduledAt.compareTo(b.scheduledAt),
      );

      return consultations;
    });
  }

  // UPDATE
  Future<void> update(
    Consultation consultation,
  ) async {
    await _collection.doc(consultation.id).update({
      ...consultation.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // DELETE
  Future<void> delete(String id) async {
    await _collection.doc(id).delete();
  }

  // Student directory for the Faculty Scheduler
  Stream<QuerySnapshot<Map<String, dynamic>>>
      watchStudents() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'student')
        .limit(100)
        .snapshots();
  }
}
