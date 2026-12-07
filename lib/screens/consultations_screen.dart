
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../models/consultation.dart';
import '../services/consultation_service.dart';

class ConsultationsScreen extends StatelessWidget {
  final String role;

  const ConsultationsScreen({
    super.key,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final userId =
        FirebaseAuth.instance.currentUser!.uid;

    final isFaculty = role == 'faculty';
    final service = ConsultationService();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isFaculty
              ? 'Manage Consultations'
              : 'My Consultations',
        ),
      ),
      floatingActionButton: isFaculty
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('New Consultation'),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) =>
                      const ConsultationForm(),
                );
              },
            )
          : null,
      body: StreamBuilder<List<Consultation>>(
        stream: service.watchConsultations(
          userId: userId,
          role: role,
        ),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Unable to load consultations. '
                  'Check your connection and '
                  'Firebase permissions.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final consultations = snapshot.data!;

          if (consultations.isEmpty) {
            return const Center(
              child: Text(
                'No consultations available.',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: consultations.length,
            itemBuilder: (context, index) {
              final item = consultations[index];

              final dateText = DateFormat(
                'MMM d, yyyy - h:mm a',
              ).format(item.scheduledAt);

              return Card(
                margin: const EdgeInsets.only(
                  bottom: 12,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Student: ${item.studentName}',
                      ),
                      Text(
                        'Schedule: $dateText',
                      ),
                      Text(
                        'Duration: ${item.durationMinutes} minutes',
                      ),
                      Text(
                        'Status: ${item.status}',
                      ),
                      if (item.notes.isNotEmpty)
                        Text(
                          'Notes: ${item.notes}',
                        ),
                      if (isFaculty) ...[
                        const Divider(),
                        Row(
                          children: [
                            TextButton.icon(
                              icon: const Icon(
                                Icons.edit_outlined,
                              ),
                              label: const Text('Edit'),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (_) =>
                                      ConsultationForm(
                                    consultation: item,
                                  ),
                                );
                              },
                            ),
                            const Spacer(),
                            TextButton.icon(
                              icon: const Icon(
                                Icons.delete_outline,
                              ),
                              label: const Text(
                                'Delete',
                              ),
                              onPressed: () =>
                                  _confirmDelete(
                                context,
                                item.id,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String id,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Consultation'),
        content: const Text(
          'Permanently delete this appointment?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await ConsultationService().delete(id);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Consultation deleted.'),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to delete consultation.',
          ),
        ),
      );
    }
  }
}

class ConsultationForm extends StatefulWidget {
  final Consultation? consultation;

  const ConsultationForm({
    super.key,
    this.consultation,
  });

  @override
  State<ConsultationForm> createState() =>
      _ConsultationFormState();
}

class _ConsultationFormState
    extends State<ConsultationForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _notes;

  late DateTime _schedule;
  late int _duration;
  late String _status;

  String? _studentId;
  String _studentName = '';

  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();

    final existing = widget.consultation;

    _title = TextEditingController(
      text: existing?.title ?? '',
    );

    _notes = TextEditingController(
      text: existing?.notes ?? '',
    );

    _schedule = existing?.scheduledAt ??
        DateTime.now().add(
          const Duration(days: 1),
        );

    _duration = existing?.durationMinutes ?? 30;
    _status = existing?.status ?? 'confirmed';
    _studentId = existing?.studentId;
    _studentName = existing?.studentName ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickSchedule() async {
    final now = DateTime.now();

    final initial = _schedule.isBefore(now)
        ? now
        : _schedule;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(
        now.year,
        now.month,
        now.day,
      ),
      lastDate: DateTime(now.year + 2),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _schedule,
      ),
    );

    if (time == null || !mounted) return;

    setState(() {
      _schedule = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_studentId == null) {
      setState(() {
        _error = 'Please select a student.';
      });
      return;
    }

    if (_status == 'confirmed' &&
        !_schedule.isAfter(DateTime.now())) {
      setState(() {
        _error =
            'Choose a future consultation schedule.';
      });
      return;
    }

    if (_status == 'completed' &&
        _schedule.isAfter(DateTime.now())) {
      setState(() {
        _error =
            'A future appointment cannot be completed.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = '';
    });

    try {
      final facultyId =
          FirebaseAuth.instance.currentUser!.uid;

      final item = Consultation(
        id: widget.consultation?.id ?? '',
        title: _title.text.trim(),
        facultyId: facultyId,
        studentId: _studentId!,
        studentName: _studentName,
        scheduledAt: _schedule,
        durationMinutes: _duration,
        notes: _notes.text.trim(),
        status: _status,
      );

      final service = ConsultationService();

      if (widget.consultation == null) {
        await service.create(item);
      } else {
        await service.update(item);
      }

      if (!mounted) return;

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error =
            'Unable to save. Check Firebase '
            'permissions and connection.';
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.consultation != null;

    return AlertDialog(
      title: Text(
        editing
            ? 'Edit Consultation'
            : 'New Consultation',
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(
                    labelText: 'Consultation Title',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final length =
                        (value ?? '').trim().length;

                    if (length < 3 ||
                        length > 100) {
                      return 'Use 3 to 100 characters.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 14),

                StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: ConsultationService()
                      .watchStudents(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Text(
                        'Unable to load students.',
                      );
                    }

                    if (!snapshot.hasData) {
                      return const LinearProgressIndicator();
                    }

                    final students =
                        snapshot.data!.docs;

                    if (students.isEmpty) {
                      return const Text(
                        'No registered students found.',
                      );
                    }

                    final selectedExists = students.any(
                      (doc) => doc.id == _studentId,
                    );

                    return DropdownButtonFormField<String>(
                      initialValue: selectedExists
                          ? _studentId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Select Student',
                        border: OutlineInputBorder(),
                      ),
                      items: students.map((doc) {
                        final data = doc.data();

                        return DropdownMenuItem<String>(
                          value: doc.id,
                          child: Text(
                            data['name'] as String? ??
                                'Student',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value == null) return;

                        final selected = students
                            .firstWhere(
                          (doc) => doc.id == value,
                        );

                        setState(() {
                          _studentId = value;
                          _studentName =
                              selected.data()['name']
                                  as String? ??
                                  'Student';
                        });
                      },
                    );
                  },
                ),

                const SizedBox(height: 14),

                OutlinedButton.icon(
                  onPressed: _pickSchedule,
                  icon: const Icon(
                    Icons.calendar_today_outlined,
                  ),
                  label: Text(
                    DateFormat(
                      'MMM d, yyyy - h:mm a',
                    ).format(_schedule),
                  ),
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<int>(
                  initialValue: _duration,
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
                  onChanged: (value) {
                    setState(() {
                      _duration = value ?? 30;
                    });
                  },
                ),

                if (editing) ...[
                  const SizedBox(height: 14),

                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'confirmed',
                        child: Text('Confirmed'),
                      ),
                      DropdownMenuItem(
                        value: 'completed',
                        child: Text('Completed'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _status =
                            value ?? 'confirmed';
                      });
                    },
                  ),
                ],

                const SizedBox(height: 14),

                TextFormField(
                  controller: _notes,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Short Note (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),

                if (_error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 12,
                    ),
                    child: Text(
                      _error,
                      style: const TextStyle(
                        color: Colors.red,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving
              ? null
              : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(
            _saving ? 'Saving...' : 'Save',
          ),
        ),
      ],
    );
  }
}
