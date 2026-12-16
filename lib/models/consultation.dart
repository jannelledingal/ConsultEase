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
  final String consultationType;
  final String groupId;
  final String bookingId;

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
    this.consultationType = 'General',
    this.groupId = '',
    this.bookingId = '',
  });

  bool get isGroup => groupId.isNotEmpty;
  bool get isBackendBooking => bookingId.isNotEmpty;

  factory Consultation.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    if (data == null) {
      throw StateError('Consultation document is missing.');
    }

    return Consultation(
      id: document.id,
      title: data['title'] as String,
      facultyId: data['facultyId'] as String,
      studentId: data['studentId'] as String,
      studentName: data['studentName'] as String,
      scheduledAt: (data['scheduledAt'] as Timestamp).toDate(),
      durationMinutes: data['durationMinutes'] as int,
      notes: data['notes'] as String? ?? '',
      status: data['status'] as String,
      consultationType: data['consultationType'] as String? ?? 'General',
      groupId: data['groupId'] as String? ?? '',
      bookingId: data['bookingId'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'title': title,
    'facultyId': facultyId,
    'studentId': studentId,
    'studentName': studentName,
    'scheduledAt': Timestamp.fromDate(scheduledAt),
    'durationMinutes': durationMinutes,
    'notes': notes,
    'status': status,
    'consultationType': consultationType,
    'groupId': groupId,
    if (bookingId.isNotEmpty) 'bookingId': bookingId,
  };

  Consultation copyWith({
    String? id,
    String? title,
    String? facultyId,
    String? studentId,
    String? studentName,
    DateTime? scheduledAt,
    int? durationMinutes,
    String? notes,
    String? status,
    String? consultationType,
    String? groupId,
    String? bookingId,
  }) {
    return Consultation(
      id: id ?? this.id,
      title: title ?? this.title,
      facultyId: facultyId ?? this.facultyId,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      consultationType: consultationType ?? this.consultationType,
      groupId: groupId ?? this.groupId,
      bookingId: bookingId ?? this.bookingId,
    );
  }
}
