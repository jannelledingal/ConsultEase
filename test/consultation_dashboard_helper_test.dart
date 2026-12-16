import 'package:flutter_test/flutter_test.dart';

import 'package:consultease/models/consultation.dart';
import 'package:consultease/utils/consultation_dashboard_helper.dart';

Consultation makeConsultation({
  String id = '1',
  String title = 'Thesis Review',
  String studentName = 'Juan Dela Cruz',
  DateTime? scheduledAt,
  String status = 'confirmed',
  String type = 'Thesis Consultation',
  String groupId = '',
}) {
  return Consultation(
    id: id,
    title: title,
    facultyId: 'faculty-1',
    studentId: 'student-1',
    studentName: studentName,
    scheduledAt: scheduledAt ?? DateTime.now().add(const Duration(days: 1)),
    durationMinutes: 30,
    notes: '',
    status: status,
    consultationType: type,
    groupId: groupId,
  );
}

void main() {
  test('empty consultation list returns zero counts', () {
    expect(ConsultationDashboardHelper.upcomingCount([]), 0);
    expect(ConsultationDashboardHelper.completedCount([]), 0);
  });

  test('confirmed future consultations count as upcoming', () {
    final consultation = makeConsultation(
      scheduledAt: DateTime.now().add(const Duration(days: 2)),
    );

    expect(ConsultationDashboardHelper.upcomingCount([consultation]), 1);
  });

  test('completed consultations count as completed', () {
    final consultation = makeConsultation(status: 'completed');

    expect(ConsultationDashboardHelper.completedCount([consultation]), 1);
  });

  test('search finds consultation title', () {
    final result = ConsultationDashboardHelper.filter(
      source: [makeConsultation(title: 'Thesis Defense')],
      search: 'thesis',
    );

    expect(result, hasLength(1));
  });

  test('search finds student name', () {
    final result = ConsultationDashboardHelper.filter(
      source: [makeConsultation(studentName: 'Maria Santos')],
      search: 'maria',
    );

    expect(result, hasLength(1));
  });

  test('status filtering works', () {
    final result = ConsultationDashboardHelper.filter(
      source: [
        makeConsultation(status: 'confirmed'),
        makeConsultation(id: '2', status: 'completed'),
      ],
      status: 'completed',
    );

    expect(result, hasLength(1));
    expect(result.first.status, 'completed');
  });

  test('consultation type filtering works', () {
    final result = ConsultationDashboardHelper.filter(
      source: [
        makeConsultation(type: 'General'),
        makeConsultation(id: '2', type: 'Project Consultation'),
      ],
      type: 'Project Consultation',
    );

    expect(result, hasLength(1));
  });

  test('date filtering works', () {
    final date = DateTime(2027, 3, 15, 10);
    final result = ConsultationDashboardHelper.filter(
      source: [
        makeConsultation(scheduledAt: date),
        makeConsultation(id: '2', scheduledAt: DateTime(2027, 3, 16, 10)),
      ],
      date: date,
    );

    expect(result, hasLength(1));
  });

  test('faculty group consultations count once', () {
    final result = ConsultationDashboardHelper.uniqueConsultations([
      makeConsultation(id: '1', groupId: 'group-1'),
      makeConsultation(id: '2', groupId: 'group-1'),
      makeConsultation(id: '3', groupId: ''),
    ], isFaculty: true);

    expect(result, hasLength(2));
  });

  test('student consultation records remain independent', () {
    final result = ConsultationDashboardHelper.uniqueConsultations([
      makeConsultation(id: '1', groupId: 'group-1'),
      makeConsultation(id: '2', groupId: 'group-1'),
    ], isFaculty: false);

    expect(result, hasLength(2));
  });

  test('weekly chart counts records in the correct days', () {
    final today = DateTime.now();
    final monday = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: today.weekday - 1));
    final wednesday = monday.add(const Duration(days: 2));
    final friday = monday.add(const Duration(days: 4));

    final counts = ConsultationDashboardHelper.weeklyCounts([
      makeConsultation(scheduledAt: wednesday),
      makeConsultation(id: '2', scheduledAt: wednesday),
      makeConsultation(id: '3', scheduledAt: friday),
    ]);

    expect(counts[0], 0);
    expect(counts[2], 2);
    expect(counts[4], 1);
  });
}
