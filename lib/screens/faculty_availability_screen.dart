import 'package:flutter/material.dart';

import '../services/availability_service.dart';

class FacultyAvailabilityScreen extends StatefulWidget {
  const FacultyAvailabilityScreen({super.key});

  @override
  State<FacultyAvailabilityScreen> createState() =>
      _FacultyAvailabilityScreenState();
}

class _FacultyAvailabilityScreenState extends State<FacultyAvailabilityScreen> {
  final AvailabilityService _service = AvailabilityService();

  final Set<int> _days = {1, 2, 3, 4, 5};

  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 16, minute: 0);

  bool _initialized = false;
  bool _saving = false;
  String? _message;

  static const List<String> _dayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  int _toMinutes(TimeOfDay time) {
    return time.hour * 60 + time.minute;
  }

  TimeOfDay _fromMinutes(int minutes) {
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  Future<void> _pickTime({required bool start}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (start) {
        _start = selected;
      } else {
        _end = selected;
      }

      _message = null;
    });
  }

  Future<void> _save() async {
    final availability = FacultyAvailability(
      weekdays: _days.toList()..sort(),
      startMinutes: _toMinutes(_start),
      endMinutes: _toMinutes(_end),
    );

    if (!availability.isValid) {
      setState(() {
        _message =
            'Select at least one day and an end time '
            'after the start time.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _message = null;
    });

    try {
      await _service.save(availability);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Availability saved successfully.')),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _message =
            'Could not save availability. '
            'Check your connection and Firestore rules.';
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Faculty Availability')),
      body: StreamBuilder<FacultyAvailability?>(
        stream: _service.watchMine(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Could not load availability. '
                  'Check Firebase permissions.',
                ),
              ),
            );
          }

          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!_initialized) {
            _initialized = true;

            final saved = snapshot.data;

            if (saved != null) {
              _days
                ..clear()
                ..addAll(saved.weekdays);

              _start = _fromMinutes(saved.startMinutes);
              _end = _fromMinutes(saved.endMinutes);
            }
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Choose the days and hours when you are '
                'available for consultations.',
              ),

              const SizedBox(height: 20),

              const Text(
                'Available Days',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: 8),

              for (int index = 0; index < 7; index++)
                CheckboxListTile(
                  value: _days.contains(index + 1),
                  title: Text(_dayNames[index]),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: _saving
                      ? null
                      : (checked) {
                          setState(() {
                            if (checked == true) {
                              _days.add(index + 1);
                            } else {
                              _days.remove(index + 1);
                            }
                          });
                        },
                ),

              const SizedBox(height: 18),

              const Text(
                'Consultation Hours',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: 8),

              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.schedule),
                      title: const Text('Start Time'),
                      subtitle: Text(_start.format(context)),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: _saving ? null : () => _pickTime(start: true),
                    ),

                    const Divider(height: 1),

                    ListTile(
                      leading: const Icon(Icons.schedule),
                      title: const Text('End Time'),
                      subtitle: Text(_end.format(context)),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: _saving ? null : () => _pickTime(start: false),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'These are weekly recurring hours. '
                'Existing consultations are not changed.',
              ),

              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(_message!, style: const TextStyle(color: Colors.red)),
              ],

              const SizedBox(height: 20),

              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Saving...' : 'Save Availability'),
              ),
            ],
          );
        },
      ),
    );
  }
}
