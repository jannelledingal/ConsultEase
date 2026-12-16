import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:consultease/screens/consultation_requests_screen.dart';
import 'package:consultease/screens/consultations_screen.dart';
import 'package:consultease/screens/portal_screen.dart';
import 'package:consultease/services/consultation_request_service.dart';

void main() {
  group('Consultation request validation', () {
    final now = DateTime(2027, 1, 15, 9);

    test('accepts valid Student request fields and trims text', () {
      final result = ConsultationRequestService.validateRequestInput(
        facultyId: 'faculty-1',
        title: '  Thesis topic  ',
        type: 'Thesis Consultation',
        preferredAt: now.add(const Duration(days: 1)),
        duration: 45,
        reason: '  Discuss chapter progress  ',
        now: now,
      );

      expect(result.title, 'Thesis topic');
      expect(result.reason, 'Discuss chapter progress');
    });

    test('rejects invalid title, type, duration, schedule, and reason', () {
      expect(
        () => ConsultationRequestService.validateRequestInput(
          facultyId: 'faculty-1',
          title: 'x',
          type: 'General',
          preferredAt: now.add(const Duration(days: 1)),
          duration: 30,
          reason: 'Valid reason',
          now: now,
        ),
        throwsStateError,
      );
      expect(
        () => ConsultationRequestService.validateRequestInput(
          facultyId: 'faculty-1',
          title: 'Valid title',
          type: 'Unknown',
          preferredAt: now.add(const Duration(days: 1)),
          duration: 30,
          reason: 'Valid reason',
          now: now,
        ),
        throwsStateError,
      );
      expect(
        () => ConsultationRequestService.validateRequestInput(
          facultyId: 'faculty-1',
          title: 'Valid title',
          type: 'General',
          preferredAt: now.add(const Duration(days: 1)),
          duration: 15,
          reason: 'Valid reason',
          now: now,
        ),
        throwsStateError,
      );
      expect(
        () => ConsultationRequestService.validateRequestInput(
          facultyId: 'faculty-1',
          title: 'Valid title',
          type: 'General',
          preferredAt: now,
          duration: 30,
          reason: 'Valid reason',
          now: now,
        ),
        throwsStateError,
      );
      expect(
        () => ConsultationRequestService.validateRequestInput(
          facultyId: 'faculty-1',
          title: 'Valid title',
          type: 'General',
          preferredAt: now.add(const Duration(days: 1)),
          duration: 30,
          reason: 'bad',
          now: now,
        ),
        throwsStateError,
      );
    });

    test('allows only Student profiles to create requests', () {
      expect(
        ConsultationRequestService.isStudentProfile({'role': 'student'}),
        isTrue,
      );
      expect(
        ConsultationRequestService.isStudentProfile({'role': 'faculty'}),
        isFalse,
      );
      expect(ConsultationRequestService.isStudentProfile(null), isFalse);
    });
  });

  group('Consultation request transitions', () {
    test('allows only pending assigned Faculty approval or decline', () {
      final pending = {'facultyId': 'faculty-1', 'status': 'pending'};

      expect(
        ConsultationRequestService.canFacultyDecide(
          request: pending,
          uid: 'faculty-1',
          decision: 'approved',
        ),
        isTrue,
      );
      expect(
        ConsultationRequestService.canFacultyDecide(
          request: pending,
          uid: 'faculty-1',
          decision: 'declined',
        ),
        isTrue,
      );
      expect(
        ConsultationRequestService.canFacultyDecide(
          request: pending,
          uid: 'faculty-2',
          decision: 'approved',
        ),
        isFalse,
      );
      expect(
        ConsultationRequestService.canFacultyDecide(
          request: {'facultyId': 'faculty-1', 'status': 'approved'},
          uid: 'faculty-1',
          decision: 'declined',
        ),
        isFalse,
      );
    });

    test('allows only owning Students to cancel pending requests', () {
      final pending = {'studentId': 'student-1', 'status': 'pending'};

      expect(
        ConsultationRequestService.canStudentCancel(
          request: pending,
          uid: 'student-1',
        ),
        isTrue,
      );
      expect(
        ConsultationRequestService.canStudentCancel(
          request: pending,
          uid: 'student-2',
        ),
        isFalse,
      );
      expect(
        ConsultationRequestService.canStudentCancel(
          request: {'studentId': 'student-1', 'status': 'approved'},
          uid: 'student-1',
        ),
        isFalse,
      );
    });
  });

  test('request status labels and colors are clear', () {
    expect(requestStatusLabel('pending'), 'PENDING');
    expect(requestStatusLabel('approved'), 'APPROVED');
    expect(requestStatusColor('approved'), Colors.green.shade700);
    expect(requestStatusColor('declined'), Colors.red.shade700);
    expect(requestStatusColor('cancelled'), Colors.red.shade700);
    expect(requestStatusColor('pending'), Colors.orange.shade800);
  });

  testWidgets('top validation banner is red and visible', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: buildTopErrorBanner('Please correct the highlighted fields.'),
        ),
      ),
    );

    expect(find.text('Please correct the highlighted fields.'), findsOneWidget);
    final banner = tester.widget<Container>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).border?.top.color ==
                Colors.red.shade400,
      ),
    );
    expect(banner.decoration, isA<BoxDecoration>());
  });

  testWidgets('portal navigation labels are role-specific', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PortalScreen(name: 'Student', role: 'student'),
      ),
    );
    expect(find.text('Request Consultation'), findsOneWidget);
    expect(find.text('Student Requests'), findsNothing);

    await tester.pumpWidget(
      const MaterialApp(
        home: PortalScreen(name: 'Faculty', role: 'faculty'),
      ),
    );
    await tester.pump();
    expect(find.text('Student Requests'), findsOneWidget);
    expect(find.text('Request Consultation'), findsNothing);
  });
}
