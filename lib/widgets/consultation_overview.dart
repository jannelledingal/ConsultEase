import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/consultation.dart';
import '../utils/consultation_dashboard_helper.dart';

class ConsultationOverview extends StatelessWidget {
  final Stream<List<Consultation>> consultationStream;
  final Stream<QuerySnapshot<Map<String, dynamic>>> requestStream;
  final bool isFaculty;

  const ConsultationOverview({
    super.key,
    required this.consultationStream,
    required this.requestStream,
    required this.isFaculty,
  });

  static const darkTeal = Color(0xFF164B48);
  static const lightTeal = Color(0xFFEAF4F1);

  Widget statisticCard({
    required String title,
    required int count,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: lightTeal,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: darkTeal, size: 22),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: darkTeal,
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget weeklyChart(List<Consultation> consultations) {
    final counts = ConsultationDashboardHelper.weeklyCounts(consultations);
    final maximum = counts.fold<int>(
      1,
      (previous, value) => value > previous ? value : previous,
    );
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Consultation Activity',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              'Appointments scheduled this week',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (index) {
                  final value = counts[index];
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('$value', style: const TextStyle(fontSize: 11)),
                          const SizedBox(height: 4),
                          Container(
                            height: 8 + (95 * value / maximum),
                            decoration: BoxDecoration(
                              color: darkTeal,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            labels[index],
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget upcomingList(List<Consultation> consultations) {
    final upcoming = ConsultationDashboardHelper.upcoming(consultations);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upcoming Consultations',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            if (upcoming.isEmpty)
              const Text(
                'No upcoming consultations.',
                style: TextStyle(color: Colors.grey),
              ),
            for (final item in upcoming)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.calendar_today_outlined,
                  color: darkTeal,
                ),
                title: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  ConsultationDashboardHelper.simpleDate(item.scheduledAt),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Consultation>>(
      stream: consultationStream,
      builder: (context, consultationSnapshot) {
        if (consultationSnapshot.hasError) {
          return const Text('Unable to load consultation summary.');
        }
        if (!consultationSnapshot.hasData) {
          return const LinearProgressIndicator();
        }

        final consultations = ConsultationDashboardHelper.uniqueConsultations(
          consultationSnapshot.data!,
          isFaculty: isFaculty,
        );
        final upcoming = ConsultationDashboardHelper.upcomingCount(
          consultations,
        );
        final completed = ConsultationDashboardHelper.completedCount(
          consultations,
        );

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: requestStream,
          builder: (context, requestSnapshot) {
            final requests = requestSnapshot.data?.docs ?? [];
            final pending = requests.where((doc) {
              return doc.data()['status'] == 'pending';
            }).length;
            final approved = requests.where((doc) {
              return doc.data()['status'] == 'approved';
            }).length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Overview',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: statisticCard(
                        title: 'Upcoming',
                        count: upcoming,
                        icon: Icons.event_available_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: statisticCard(
                        title: 'Completed',
                        count: completed,
                        icon: Icons.check_circle_outline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: statisticCard(
                        title: 'Pending Requests',
                        count: pending,
                        icon: Icons.pending_actions_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: statisticCard(
                        title: isFaculty
                            ? 'Total Consultations'
                            : 'Approved Requests',
                        count: isFaculty ? consultations.length : approved,
                        icon: Icons.assignment_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                upcomingList(consultations),
                if (isFaculty) ...[
                  const SizedBox(height: 12),
                  weeklyChart(consultations),
                ],
                if (requestSnapshot.hasError)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text(
                      'Request statistics are unavailable.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                if (requestSnapshot.connectionState == ConnectionState.waiting)
                  const LinearProgressIndicator(),
              ],
            );
          },
        );
      },
    );
  }
}
