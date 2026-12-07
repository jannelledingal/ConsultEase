
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'consultations_screen.dart';

class PortalScreen extends StatelessWidget {
  final String name;
  final String role;

  const PortalScreen({
    super.key,
    required this.name,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final isFaculty = role == 'faculty';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isFaculty
              ? 'ConsultEase - Faculty'
              : 'ConsultEase - Student',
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
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isFaculty
                ? 'Faculty Dashboard'
                : 'Student Dashboard',
            style: const TextStyle(
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 24),

          Card(
            child: ListTile(
              leading: const Icon(
                Icons.calendar_month_outlined,
              ),
              title: Text(
                isFaculty
                    ? 'Manage Consultations'
                    : 'My Consultations',
              ),
              subtitle: Text(
                isFaculty
                    ? 'Create, view, edit, and delete schedules'
                    : 'View your consultation appointments',
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                size: 16,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ConsultationsScreen(
                      role: role,
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          const Card(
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
