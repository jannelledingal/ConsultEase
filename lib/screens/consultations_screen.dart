import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/consultation.dart';
import '../services/consultation_service.dart';
import '../utils/consultation_dashboard_helper.dart';

/// ConsultEase Faculty/Student consultations using Spark Firestore only.
class ConsultationsScreen extends StatefulWidget {
  final String role;

  const ConsultationsScreen({super.key, required this.role});

  @override
  State<ConsultationsScreen> createState() => _ConsultationsScreenState();
}

class _ConsultationsScreenState extends State<ConsultationsScreen> {
  final ConsultationService _service = ConsultationService();
  final TextEditingController _consultationSearchController =
      TextEditingController();
  late final Stream<List<Consultation>> _stream;
  String consultationSearch = '';
  String consultationStatusFilter = 'All';
  String consultationTypeFilter = 'All';
  DateTime? consultationDateFilter;

  @override
  void initState() {
    super.initState();
    _stream = _service.watchConsultations(
      userId: FirebaseAuth.instance.currentUser!.uid,
      role: widget.role,
    );
  }

  @override
  void dispose() {
    _consultationSearchController.dispose();
    super.dispose();
  }

  Widget _filterControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _consultationSearchController,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search consultations',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              setState(() {
                consultationSearch = value;
              });
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: consultationStatusFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Statuses')),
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
                    if (value != null) {
                      setState(() => consultationStatusFilter = value);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: consultationTypeFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All Types')),
                    DropdownMenuItem(value: 'General', child: Text('General')),
                    DropdownMenuItem(
                      value: 'Academic Advising',
                      child: Text('Academic Advising'),
                    ),
                    DropdownMenuItem(
                      value: 'Project Consultation',
                      child: Text('Project Consultation'),
                    ),
                    DropdownMenuItem(
                      value: 'Thesis Consultation',
                      child: Text('Thesis Consultation'),
                    ),
                    DropdownMenuItem(
                      value: 'Grade Consultation',
                      child: Text('Grade Consultation'),
                    ),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => consultationTypeFilter = value);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.date_range),
                label: const Text('Filter Date'),
                onPressed: () async {
                  final selected = await showDatePicker(
                    context: context,
                    initialDate: consultationDateFilter ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (selected != null && mounted) {
                    setState(() => consultationDateFilter = selected);
                  }
                },
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  _consultationSearchController.clear();
                  setState(() {
                    consultationDateFilter = null;
                    consultationSearch = '';
                    consultationStatusFilter = 'All';
                    consultationTypeFilter = 'All';
                  });
                },
                child: const Text('Clear Filters'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final faculty = widget.role == 'faculty';
    return Scaffold(
      appBar: AppBar(
        title: Text(faculty ? 'Manage Consultations' : 'My Consultations'),
      ),
      floatingActionButton: faculty
          ? FloatingActionButton.extended(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const ConsultationForm(),
              ),
              icon: const Icon(Icons.add),
              label: const Text('New Consultation'),
            )
          : null,
      body: StreamBuilder<List<Consultation>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Unable to load consultations. Check Firebase permissions '
                  'and your internet connection.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data!;
          final filteredConsultations = ConsultationDashboardHelper.filter(
            source: all,
            search: consultationSearch,
            status: consultationStatusFilter,
            type: consultationTypeFilter,
            date: consultationDateFilter,
          );
          final visible = <Consultation>[];
          final seenGroups = <String>{};
          for (final item in filteredConsultations) {
            if (faculty && item.isGroup && !seenGroups.add(item.groupId)) {
              continue;
            }
            visible.add(item);
          }
          return Column(
            children: [
              _filterControls(),
              Expanded(
                child: visible.isEmpty
                    ? const Center(
                        child: Text('No consultations match the filters.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: visible.length,
                        itemBuilder: (context, index) {
                          final item = visible[index];
                          final members = item.isGroup
                              ? all.where(
                                  (other) => other.groupId == item.groupId,
                                )
                              : <Consultation>[item];
                          final studentNames = members
                              .map((e) => e.studentName)
                              .toSet()
                              .join(', ');
                          final time = DateFormat('MMM d, yyyy - h:mm a')
                              .format(item.scheduledAt);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (item.isGroup) ...[
                                    const SizedBox(height: 8),
                                    const Chip(
                                      avatar: Icon(
                                        Icons.groups_outlined,
                                        size: 18,
                                      ),
                                      label: Text('Group Consultation'),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Text('Type: ${item.consultationType}'),
                                  const SizedBox(height: 5),
                                  Text(
                                    faculty && item.isGroup
                                        ? 'Students: $studentNames'
                                        : 'Student: ${item.studentName}',
                                  ),
                                  const SizedBox(height: 5),
                                  Text('Schedule: $time'),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Duration: ${item.durationMinutes} minutes',
                                  ),
                                  const SizedBox(height: 5),
                                  Text('Status: ${item.status.toUpperCase()}'),
                                  if (item.notes.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text('Notes: ${item.notes}'),
                                  ],
                                  if (item.isBackendBooking) ...[
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Older backend-managed booking: view only in Spark mode.',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ],
                                  if (faculty) ...[
                                    const Divider(),
                                    Row(
                                      children: [
                                        TextButton.icon(
                                          onPressed:
                                              item.status == 'completed' ||
                                                  item.isBackendBooking
                                              ? null
                                              : () => showDialog<void>(
                                                  context: context,
                                                  builder: (_) =>
                                                      ConsultationForm(
                                                        consultation: item,
                                                      ),
                                                ),
                                          icon: const Icon(Icons.edit_outlined),
                                          label: const Text('Edit'),
                                        ),
                                        const Spacer(),
                                        TextButton.icon(
                                          onPressed: item.isBackendBooking
                                              ? null
                                              : () => _confirmDelete(item),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                          label: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(Consultation item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          item.isGroup ? 'Delete Group Consultation' : 'Delete Consultation',
        ),
        content: Text(
          item.isGroup
              ? 'Delete this consultation for every student in the group?'
              : 'Permanently delete this consultation?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      if (item.isGroup) {
        await _service.deleteGroup(item.groupId);
      } else {
        await _service.delete(item.id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Consultation deleted successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to delete: $error')));
    }
  }
}

Widget buildTopErrorBanner(String message) {
  if (message.isEmpty) {
    return const SizedBox.shrink();
  }

  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.red.shade50,
      border: Border.all(color: Colors.red.shade400),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline, color: Colors.red.shade700),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: TextStyle(color: Colors.red.shade900, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

class ConsultationForm extends StatefulWidget {
  final Consultation? consultation;
  const ConsultationForm({super.key, this.consultation});

  @override
  State<ConsultationForm> createState() => _ConsultationFormState();
}

class _ConsultationFormState extends State<ConsultationForm> {
  final _formKey = GlobalKey<FormState>();
  final _service = ConsultationService();
  final _search = TextEditingController();
  final Map<String, String> _selectedStudents = {};

  late final TextEditingController _title;
  late final TextEditingController _notes;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _studentsStream;
  late DateTime _schedule;
  late int _duration;
  late String _status;
  late String _type;
  bool _saving = false;
  String _error = '';

  bool get _editing => widget.consultation != null;

  @override
  void initState() {
    super.initState();
    final old = widget.consultation;
    _title = TextEditingController(text: old?.title ?? '');
    _notes = TextEditingController(text: old?.notes ?? '');
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _schedule =
        old?.scheduledAt ??
        DateTime(
          tomorrow.year,
          tomorrow.month,
          tomorrow.day,
          tomorrow.hour,
          ((tomorrow.minute + 14) ~/ 15) * 15,
        );
    _duration = old?.durationMinutes ?? 30;
    _status = old?.status ?? 'confirmed';
    final oldType = old?.consultationType ?? 'General';
    _type = ConsultationService.consultationTypes.contains(oldType)
        ? oldType
        : 'General';
    if (old != null) {
      _selectedStudents[old.studentId] = old.studentName;
    }
    _studentsStream = _service.watchStudents();
    _search.addListener(_refreshSearch);
  }

  void _refreshSearch() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _search.removeListener(_refreshSearch);
    _search.dispose();
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickSchedule() async {
    final now = DateTime.now();
    final initial = _schedule.isBefore(now) ? now : _schedule;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_schedule),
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
      _error = '';
    });
  }

  void _toggleStudent({
    required String id,
    required String name,
    required bool selected,
  }) {
    if (_saving) return;
    setState(() {
      if (selected) {
        if (_selectedStudents.length >= ConsultationService.maxGroupStudents) {
          _error = 'Maximum of five students per consultation.';
          return;
        }
        _selectedStudents[id] = name;
      } else {
        _selectedStudents.remove(id);
      }
      _error = '';
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      setState(() {
        _error = 'Please correct the highlighted fields.';
      });
      return;
    }
    final old = widget.consultation;
    if (_selectedStudents.isEmpty) {
      setState(() => _error = 'Select at least one student.');
      return;
    }
    if (old != null &&
        (_schedule != old.scheduledAt || _duration != old.durationMinutes)) {
      setState(() {
        _error = 'Existing appointments cannot be rescheduled in Spark mode.';
      });
      return;
    }
    if (_status == 'confirmed' && !_schedule.isAfter(DateTime.now())) {
      setState(() => _error = 'Choose a future schedule.');
      return;
    }
    if (_status == 'completed' && _schedule.isAfter(DateTime.now())) {
      setState(() => _error = 'A future consultation cannot be completed.');
      return;
    }
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      if (old == null) {
        await _service.createGroup(
          title: _title.text.trim(),
          consultationType: _type,
          students: _selectedStudents.entries
              .map((entry) => {'id': entry.key, 'name': entry.value})
              .toList(),
          scheduledAt: _schedule,
          durationMinutes: _duration,
          notes: _notes.text.trim(),
        );
      } else {
        if (old.isBackendBooking) {
          throw const ScheduleException(
            'Backend-managed bookings are read-only in Spark mode.',
          );
        }
        final updated = old.copyWith(
          title: _title.text.trim(),
          scheduledAt: _schedule,
          durationMinutes: _duration,
          notes: _notes.text.trim(),
          status: _status,
          consultationType: _type,
        );
        if (old.isGroup) {
          await _service.updateGroup(updated);
        } else {
          await _service.update(updated);
        }
      }
      if (!mounted) return;
      Navigator.pop(context);
    } on ScheduleException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } on FirebaseException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.code == 'permission-denied'
            ? 'Permission denied. Check the published Firestore rules.'
            : (error.message ?? error.code);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Unable to save: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _studentSelection() {
    final old = widget.consultation;
    if (old != null) {
      return InputDecorator(
        decoration: InputDecoration(
          labelText: old.isGroup
              ? 'Group Member (Read Only)'
              : 'Selected Student',
          border: const OutlineInputBorder(),
        ),
        child: Text(old.studentName),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _search,
          enabled: !_saving,
          decoration: const InputDecoration(
            labelText: 'Search Students',
            hintText: 'Enter student name',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _studentsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Unable to load registered students.');
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final search = _search.text.trim().toLowerCase();
            final students = snapshot.data!.docs.where((doc) {
              final name = (doc.data()['name'] as String? ?? '').toLowerCase();
              return name.contains(search);
            }).toList();
            students.sort(
              (a, b) => (a.data()['name'] as String? ?? '').compareTo(
                b.data()['name'] as String? ?? '',
              ),
            );
            if (students.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(12),
                child: Text('No matching students found.'),
              );
            }
            return Container(
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: students.length,
                itemBuilder: (context, index) {
                  final doc = students[index];
                  final name = doc.data()['name'] as String? ?? 'Student';
                  return CheckboxListTile(
                    dense: true,
                    value: _selectedStudents.containsKey(doc.id),
                    title: Text(name),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: _saving
                        ? null
                        : (value) => _toggleStudent(
                            id: doc.id,
                            name: name,
                            selected: value == true,
                          ),
                  );
                },
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Text(
          'Selected Students: ${_selectedStudents.length} / '
          '${ConsultationService.maxGroupStudents}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _selectedStudents.entries.map((entry) {
            return InputChip(
              label: Text(entry.value),
              onDeleted: _saving
                  ? null
                  : () => _toggleStudent(
                      id: entry.key,
                      name: entry.value,
                      selected: false,
                    ),
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheduleLocked = _editing;
    return AlertDialog(
      title: Text(_editing ? 'Edit Consultation' : 'New Consultation'),
      content: SizedBox(
        width: 420,
        height: MediaQuery.sizeOf(context).height * 0.58,
        child: Column(
          children: [
            buildTopErrorBanner(_error),
            Expanded(
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _title,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: 'Consultation Title',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final length = (value ?? '').trim().length;
                          return length < 3 || length > 100
                              ? 'Use 3 to 100 characters.'
                              : null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _type,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Consultation Type',
                          border: OutlineInputBorder(),
                        ),
                        items: ConsultationService.consultationTypes
                            .map(
                              (type) => DropdownMenuItem(
                                value: type,
                                child: Text(
                                  type,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _type = value);
                                }
                              },
                      ),
                      const SizedBox(height: 14),
                      _studentSelection(),
                      const SizedBox(height: 14),
                      const Text(
                        'Consultation Schedule',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _saving || scheduleLocked
                            ? null
                            : _pickSchedule,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          DateFormat('MMM d, yyyy - h:mm a').format(_schedule),
                        ),
                      ),
                      if (scheduleLocked)
                        const Text(
                          'The schedule is fixed for existing appointments.',
                          style: TextStyle(fontSize: 12),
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
                        onChanged: _saving || scheduleLocked
                            ? null
                            : (value) =>
                                  setState(() => _duration = value ?? 30),
                      ),
                      if (_editing) ...[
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
                          onChanged: _saving
                              ? null
                              : (value) => setState(
                                  () => _status = value ?? 'confirmed',
                                ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _notes,
                        enabled: !_saving,
                        maxLines: 3,
                        maxLength: 500,
                        decoration: const InputDecoration(
                          labelText: 'Short Note (Optional)',
                          border: OutlineInputBorder(),
                        ),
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
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
