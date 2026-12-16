import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/consultation_request_service.dart';

Color requestStatusColor(String status) {
  switch (status) {
    case 'approved':
      return Colors.green.shade700;
    case 'declined':
    case 'cancelled':
      return Colors.red.shade700;
    default:
      return Colors.orange.shade800;
  }
}

String requestStatusLabel(String status) => status.toUpperCase();

class ConsultationRequestsScreen extends StatefulWidget {
  final String role;

  const ConsultationRequestsScreen({super.key, required this.role});

  @override
  State<ConsultationRequestsScreen> createState() =>
      _ConsultationRequestsScreenState();
}

class _ConsultationRequestsScreenState
    extends State<ConsultationRequestsScreen> {
  final service = ConsultationRequestService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> requestStream;

  bool get isFaculty => widget.role == 'faculty';

  @override
  void initState() {
    super.initState();
    requestStream = service.requests(widget.role);
  }

  String formatDate(Timestamp? value) {
    if (value == null) return 'No schedule';

    final date = value.toDate();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$month/$day/$year $hour:$minute $period';
  }

  Future<void> updateRequest(String id, String status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Action'),
        content: Text('Mark this request as $status?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      if (status == 'cancelled') {
        await service.cancel(id);
      } else {
        await service.decide(requestId: id, decision: status);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Request $status.')));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $error')));
    }
  }

  Widget requestCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final status = data['status'] as String? ?? 'pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    data['title'] as String? ?? 'Consultation',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  requestStatusLabel(status),
                  style: TextStyle(
                    color: requestStatusColor(status),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              isFaculty
                  ? 'Student: ${data['studentName']}'
                  : 'Faculty: ${data['facultyName']}',
            ),

            const SizedBox(height: 6),

            Text('Type: ${data['consultationType']}'),

            const SizedBox(height: 6),

            Text('Preferred: ${formatDate(data['preferredAt'] as Timestamp?)}'),

            const SizedBox(height: 6),

            Text('Duration: ${data['durationMinutes']} minutes'),

            const SizedBox(height: 6),

            Text('Reason: ${data['reason']}'),

            if (status == 'approved') ...[
              const SizedBox(height: 10),
              const Text(
                'Approved request. Faculty must still create '
                'the actual consultation appointment.',
                style: TextStyle(fontSize: 12),
              ),
            ],

            if (status == 'pending' && isFaculty) ...[
              const Divider(),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () => updateRequest(doc.id, 'declined'),
                    child: const Text('Decline'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => updateRequest(doc.id, 'approved'),
                      child: const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ],

            if (status == 'pending' && !isFaculty) ...[
              const Divider(),
              TextButton.icon(
                onPressed: () => updateRequest(doc.id, 'cancelled'),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Cancel Request'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFA),
      appBar: AppBar(
        title: Text(
          isFaculty ? 'Student Requests' : 'My Consultation Requests',
        ),
      ),

      floatingActionButton: isFaculty
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (_) => const ConsultationRequestForm(),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('New Request'),
            ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: requestStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Unable to load requests. '
                  'Check Firestore Security Rules.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs.toList();

          docs.sort((a, b) {
            final aTime = a.data()['createdAt'] as Timestamp?;
            final bTime = b.data()['createdAt'] as Timestamp?;

            return (bTime?.millisecondsSinceEpoch ?? 0).compareTo(
              aTime?.millisecondsSinceEpoch ?? 0,
            );
          });

          if (docs.isEmpty) {
            return const Center(child: Text('No consultation requests yet.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: docs.length,
            itemBuilder: (context, index) => requestCard(docs[index]),
          );
        },
      ),
    );
  }
}

// ==========================================================
// STUDENT REQUEST FORM
// ==========================================================

class ConsultationRequestForm extends StatefulWidget {
  const ConsultationRequestForm({super.key});

  @override
  State<ConsultationRequestForm> createState() =>
      _ConsultationRequestFormState();
}

class _ConsultationRequestFormState extends State<ConsultationRequestForm> {
  final service = ConsultationRequestService();

  final formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final reasonController = TextEditingController();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> facultyStream;

  String? facultyId;
  String type = 'General';

  int duration = 30;

  DateTime preferred = DateTime.now().add(const Duration(days: 1));

  bool saving = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    facultyStream = service.facultyList();
  }

  @override
  void dispose() {
    titleController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  Future<void> selectSchedule() async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: preferred.isAfter(now) ? preferred : now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(preferred),
    );

    if (time == null || !mounted) return;

    setState(() {
      preferred = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      error = '';
    });
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) {
      setState(() {
        error = 'Please correct the highlighted fields.';
      });
      return;
    }

    if (facultyId == null) {
      setState(() {
        error = 'Please select a Faculty member.';
      });
      return;
    }

    if (!preferred.isAfter(DateTime.now())) {
      setState(() {
        error = 'Please select a future schedule.';
      });
      return;
    }

    setState(() {
      saving = true;
      error = '';
    });

    try {
      await service.createRequest(
        facultyId: facultyId!,
        title: titleController.text,
        type: type,
        preferredAt: preferred,
        duration: duration,
        reason: reasonController.text,
      );

      if (!mounted) return;

      Navigator.pop(context);
    } catch (exception) {
      if (!mounted) return;

      setState(() {
        error = exception.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  Widget errorBanner() {
    if (error.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        border: Border.all(color: Colors.red),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 8),
          Expanded(
            child: Text(error, style: TextStyle(color: Colors.red.shade900)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Request Consultation'),

      content: SizedBox(
        width: 420,
        height: MediaQuery.sizeOf(context).height * 0.58,

        child: Column(
          children: [
            errorBanner(),

            Expanded(
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: facultyStream,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return const Text(
                              'Unable to load Faculty accounts.',
                            );
                          }

                          if (!snapshot.hasData) {
                            return const LinearProgressIndicator();
                          }

                          final faculty = snapshot.data!.docs;

                          return DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: facultyId,
                            decoration: const InputDecoration(
                              labelText: 'Select Faculty',
                              border: OutlineInputBorder(),
                            ),
                            items: faculty.map((doc) {
                              return DropdownMenuItem(
                                value: doc.id,
                                child: Text(
                                  doc.data()['name'] as String? ?? 'Faculty',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: saving
                                ? null
                                : (value) {
                                    setState(() {
                                      facultyId = value;
                                      error = '';
                                    });
                                  },
                          );
                        },
                      ),

                      const SizedBox(height: 12),

                      TextFormField(
                        controller: titleController,
                        maxLength: 100,
                        decoration: const InputDecoration(
                          labelText: 'Consultation Title',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final length = (value ?? '').trim().length;

                          if (length < 3 || length > 100) {
                            return 'Enter 3–100 characters.';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        initialValue: type,
                        decoration: const InputDecoration(
                          labelText: 'Consultation Type',
                          border: OutlineInputBorder(),
                        ),
                        items: ConsultationRequestService.consultationTypes
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() {
                                    type = value;
                                  });
                                }
                              },
                      ),

                      const SizedBox(height: 12),

                      OutlinedButton.icon(
                        onPressed: saving ? null : selectSchedule,
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          '${preferred.month}/${preferred.day}/${preferred.year} '
                          '${preferred.hour.toString().padLeft(2, '0')}:'
                          '${preferred.minute.toString().padLeft(2, '0')}',
                        ),
                      ),

                      const SizedBox(height: 12),

                      DropdownButtonFormField<int>(
                        initialValue: duration,
                        decoration: const InputDecoration(
                          labelText: 'Duration',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 30,
                            child: Text('30 minutes'),
                          ),
                          DropdownMenuItem(
                            value: 45,
                            child: Text('45 minutes'),
                          ),
                          DropdownMenuItem(
                            value: 60,
                            child: Text('60 minutes'),
                          ),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() {
                                    duration = value;
                                  });
                                }
                              },
                      ),

                      const SizedBox(height: 12),

                      TextFormField(
                        controller: reasonController,
                        maxLines: 3,
                        maxLength: 500,
                        decoration: const InputDecoration(
                          labelText: 'Reason for Consultation',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final length = (value ?? '').trim().length;

                          if (length < 5 || length > 500) {
                            return 'Enter 5–500 characters.';
                          }

                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: saving ? null : submit,
          child: Text(saving ? 'Submitting...' : 'Submit Request'),
        ),
      ],
    );
  }
}
