import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../services/auth_service.dart';
import '../services/consultation_service.dart';
import '../services/consultation_request_service.dart';
import '../widgets/consultation_overview.dart';
import 'consultation_requests_screen.dart';
import 'consultations_screen.dart';
import 'faculty_availability_screen.dart';

class PortalScreen extends StatelessWidget {
  final String name;
  final String role;

  const PortalScreen({super.key, required this.name, required this.role});

  @override
  Widget build(BuildContext context) {
    final isFaculty = role == 'faculty';

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF164B48),
        title: Text(
          isFaculty ? 'ConsultEase - Faculty' : 'ConsultEase - Student',
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().logout();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Welcome, $name!',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF164B48),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            isFaculty ? 'Faculty Dashboard' : 'Student Dashboard',
            style: const TextStyle(fontSize: 17),
          ),

          const SizedBox(height: 24),

          if (Firebase.apps.isNotEmpty &&
              FirebaseAuth.instance.currentUser != null) ...[
            ConsultationOverview(
              isFaculty: isFaculty,
              consultationStream: ConsultationService().watchConsultations(
                userId: FirebaseAuth.instance.currentUser!.uid,
                role: role,
              ),
              requestStream: ConsultationRequestService().requests(role),
            ),
            const SizedBox(height: 24),
          ],

          // CONSULTATION MANAGEMENT
          Card(
            color: const Color(0xFFEAF4F1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: ListTile(
              leading: const Icon(
                Icons.calendar_month_outlined,
                color: Color(0xFF164B48),
              ),
              title: Text(
                isFaculty ? 'Manage Consultations' : 'My Consultations',
              ),
              subtitle: Text(
                isFaculty
                    ? 'Create, view, edit, and delete schedules'
                    : 'View your consultation appointments',
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ConsultationsScreen(role: role),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          Card(
            color: const Color(0xFFEAF4F1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: ListTile(
              leading: const Icon(
                Icons.assignment_outlined,
                color: Color(0xFF164B48),
              ),
              title: Text(
                isFaculty ? 'Student Requests' : 'Request Consultation',
              ),
              subtitle: Text(
                isFaculty
                    ? 'Review and respond to student requests'
                    : 'Submit a preferred consultation schedule',
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Color(0xFF164B48),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ConsultationRequestsScreen(role: role),
                  ),
                );
              },
            ),
          ),

          // FACULTY AVAILABILITY
          if (isFaculty) ...[
            const SizedBox(height: 12),

            Card(
              color: const Color(0xFFEAF4F1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.event_available_outlined,
                  color: Color(0xFF164B48),
                ),
                title: const Text('Faculty Availability'),
                subtitle: const Text('Choose your consultation days and hours'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FacultyAvailabilityScreen(),
                    ),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 12),

          const Card(
            color: Color(0xFFEAF4F1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('About ConsultEase'),
              subtitle: Text(
                'Faculty–Student Consultation '
                'Scheduling and Management System',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
