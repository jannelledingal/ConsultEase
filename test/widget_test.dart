
import 'package:flutter_test/flutter_test.dart';
import 'package:consultease/models/consultation.dart';

void main() {
  test('Consultation model stores appointment data', () {
    final appointment = Consultation(
      id: 'test-001',
      title: 'Research Consultation',
      facultyId: 'faculty-001',
      studentId: 'student-001',
      studentName: 'Test Student',
      scheduledAt: DateTime(2027, 1, 15, 9, 30),
      durationMinutes: 30,
      notes: 'Discuss research progress.',
      status: 'confirmed',
    );

    final data = appointment.toMap();

    expect(data['title'], 'Research Consultation');
    expect(data['studentId'], 'student-001');
    expect(data['durationMinutes'], 30);
    expect(data['status'], 'confirmed');
    expect(data['notes'], 'Discuss research progress.');
  });
}
