
import 'package:cloud_firestore/cloud_firestore.dart';

class Consultation {
  final String id;
  final String title;
  final String facultyId;
  final String studentId;
  final String studentName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String notes;
  final String status;

  const Consultation({
    required this.id,
    required this.title,
    required this.facultyId,
    required this.studentId,
    required this.studentName,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.notes,
    required this.status,
  });

  factory Consultation.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;

    return Consultation(
      id: doc.id,
      title: data['title'] as String,
      facultyId: data['facultyId'] as String,
      studentId: data['studentId'] as String,
      studentName: data['studentName'] as String,
      scheduledAt:
          (data['scheduledAt'] as Timestamp).toDate(),
      durationMinutes: data['durationMinutes'] as int,
      notes: data['notes'] as String,
      status: data['status'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'facultyId': facultyId,
      'studentId': studentId,
      'studentName': studentName,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'durationMinutes': durationMinutes,
      'notes': notes,
      'status': status,
    };
  }
}
