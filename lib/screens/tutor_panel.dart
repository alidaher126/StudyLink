import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'tutor_bookings_screen.dart';
import '../services/notification_service.dart';
class TutorPanel extends StatefulWidget {
  final String token;
  final String userName;

  const TutorPanel({
    super.key,
    required this.token,
    required this.userName,
  });

  @override
  State<TutorPanel> createState() => _TutorPanelState();
}

class _TutorPanelState extends State<TutorPanel> {
  List<dynamic> subjects = [];
  List<dynamic> rooms = [];
  List<dynamic> slots = [];

  bool loading = true;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  DateTime parseTime(String value) {
    return DateTime.parse(
      '${value.replaceFirst(' ', 'T')}Z',
    ).toLocal();
  }

  String databaseTime(DateTime value) {
    return value.toUtc()
        .toIso8601String()
        .split('.')
        .first
        .replaceFirst('T', ' ');
  }

  Future<void> loadData() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final catalog = await ApiService.get(
        'catalog.php',
        token: widget.token,
      );

      final result = await ApiService.get(
        'tutor_slots.php',
        token: widget.token,
      );

      if (!mounted) return;

      if (catalog['success'] == true &&
          result['success'] == true) {
        setState(() {
          subjects = catalog['subjects'];
          rooms = catalog['rooms'];
          slots = result['slots'];
        });
        await NotificationService.syncBookings(
          slots.where((slot) =>
          slot['status'] == 'open' &&
              (int.tryParse(slot['booked_count'].toString()) ?? 0) > 0
          ).map((slot) => {
            ...Map<String, dynamic>.from(slot),
            'slot_id': slot['id'],
            'status': 'booked',
          }).toList(),
          role: 'tutor',
        );
      } else {
        setState(() {
          error = 'Could not load tutor data';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'Could not connect to server';
        });
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> manageSlot(
      Map<String, dynamic> data,
      ) async {
    setState(() => busy = true);

    try {
      final result = await ApiService.post(
        'tutor_slots.php',
        data,
        token: widget.token,
      );

      if (!mounted) return;

      message(result['message'] ?? 'Request failed');

      if (result['success'] == true) {
        await loadData();
      }
    } catch (e) {
      if (mounted) {
        message('Could not connect to server');
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> openSlotForm([dynamic slot]) async {
    String? subjectId =
    slot?['subject_id']?.toString();

    String? roomId =
    slot?['room_id']?.toString();

    DateTime date = slot == null
        ? DateTime.now().add(const Duration(days: 1))
        : parseTime(slot['start_time']);

    TimeOfDay start = slot == null
        ? const TimeOfDay(hour: 10, minute: 0)
        : TimeOfDay.fromDateTime(
      parseTime(slot['start_time']),
    );

    TimeOfDay end = slot == null
        ? const TimeOfDay(hour: 11, minute: 0)
        : TimeOfDay.fromDateTime(
      parseTime(slot['end_time']),
    );

    String? formError;

    final result =
    await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              scrollable: true,

              title: Text(
                slot == null
                    ? 'Create Availability'
                    : 'Edit Availability',
              ),

              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                CrossAxisAlignment.stretch,

                children: [
                  DropdownButtonFormField<String>(
                    value: subjectId,
                    isExpanded: true,

                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      border: OutlineInputBorder(),
                    ),

                    items: subjects.map((subject) {
                      return DropdownMenuItem<String>(
                        value: subject['id'].toString(),
                        child: Text(subject['name']),
                      );
                    }).toList(),

                    onChanged: (value) {
                      updateDialog(() => subjectId = value);
                    },
                  ),

                  const SizedBox(height: 15),

                  DropdownButtonFormField<String>(
                    value: roomId,
                    isExpanded: true,

                    decoration: const InputDecoration(
                      labelText: 'Room',
                      border: OutlineInputBorder(),
                    ),

                    items: rooms.map((room) {
                      return DropdownMenuItem<String>(
                        value: room['id'].toString(),
                        child: Text(
                          "${room['name']} (${room['capacity']} seats)",
                        ),
                      );
                    }).toList(),

                    onChanged: (value) {
                      updateDialog(() => roomId = value);
                    },
                  ),

                  const SizedBox(height: 15),

                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today),

                    label: Text(
                      MaterialLocalizations.of(context)
                          .formatMediumDate(date),
                    ),

                    onPressed: () async {
                      final selected = await showDatePicker(
                        context: dialogContext,
                        initialDate: date,
                        firstDate: DateUtils.dateOnly(
                          DateTime.now(),
                        ),
                        lastDate: DateTime(
                          DateTime.now().year + 5,
                        ),
                      );

                      if (selected != null &&
                          dialogContext.mounted) {
                        updateDialog(() => date = selected);
                      }
                    },
                  ),

                  OutlinedButton.icon(
                    icon: const Icon(Icons.access_time),
                    label: Text(
                      'Start: ${start.format(context)}',
                    ),

                    onPressed: () async {
                      final selected = await showTimePicker(
                        context: dialogContext,
                        initialTime: start,
                      );

                      if (selected != null &&
                          dialogContext.mounted) {
                        updateDialog(() => start = selected);
                      }
                    },
                  ),

                  OutlinedButton.icon(
                    icon: const Icon(Icons.access_time),
                    label: Text(
                      'End: ${end.format(context)}',
                    ),

                    onPressed: () async {
                      final selected = await showTimePicker(
                        context: dialogContext,
                        initialTime: end,
                      );

                      if (selected != null &&
                          dialogContext.mounted) {
                        updateDialog(() => end = selected);
                      }
                    },
                  ),

                  if (formError != null)
                    Text(
                      formError!,
                      style: const TextStyle(
                        color: Colors.red,
                      ),
                    ),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Cancel'),
                ),

                FilledButton(
                  onPressed: () {
                    final startDate = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      start.hour,
                      start.minute,
                    );

                    final endDate = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      end.hour,
                      end.minute,
                    );

                    if (subjectId == null ||
                        roomId == null ||
                        !startDate.isAfter(DateTime.now()) ||
                        !endDate.isAfter(startDate)) {
                      updateDialog(() {
                        formError =
                        'Select valid slot details and times';
                      });
                      return;
                    }

                    Navigator.pop(
                      context,
                      <String, dynamic>{
                        'action': slot == null
                            ? 'create'
                            : 'update',
                        if (slot != null)
                          'slot_id': slot['id'],
                        'subject_id': subjectId,
                        'room_id': roomId,
                        'start_time': databaseTime(startDate),
                        'end_time': databaseTime(endDate),
                      },
                    );
                  },

                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null && mounted) {
      await manageSlot(result);
    }
  }

  Future<void> cancelSlot(dynamic slot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel availability?'),

        content: const Text(
          'This slot will no longer be available for students.',
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep slot'),
          ),

          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel slot'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await manageSlot({
        'action': 'cancel',
        'slot_id': slot['id'],
      });
    }
  }

  Widget slotCard(dynamic slot) {
    final start = parseTime(slot['start_time']);
    final end = parseTime(slot['end_time']);

    final date = MaterialLocalizations.of(context)
        .formatMediumDate(start);

    final booked = int.tryParse(
      slot['booked_count'].toString(),
    ) ?? 0;

    final editable = slot['status'] == 'open' &&
        start.isAfter(DateTime.now()) &&
        booked == 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              slot['subject_name'],
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(date),

            Text(
              '${TimeOfDay.fromDateTime(start).format(context)}'
                  ' - '
                  '${TimeOfDay.fromDateTime(end).format(context)}',
            ),

            Text("Room: ${slot['room_name']}"),

            Text(
              "Reservations: $booked / ${slot['capacity']}",
            ),

            Text("Status: ${slot['status']}"),

            if (editable)
              Row(
                mainAxisAlignment:
                MainAxisAlignment.end,

                children: [
                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : () => openSlotForm(slot),

                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),

                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : () => cancelSlot(slot),

                    icon: const Icon(Icons.cancel),
                    label: const Text('Cancel'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(error!),
            FilledButton(
              onPressed: loadData,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadData,

      child: ListView(
        padding: const EdgeInsets.all(20),

        children: [
          Text(
            'Welcome, ${widget.userName}',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          FilledButton.icon(
            onPressed: busy ? null : () => openSlotForm(),
            icon: const Icon(Icons.add),
            label: const Text('Create Availability'),
          ),
          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TutorBookingsScreen(
                    token: widget.token,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.people_outline),
            label: const Text('Booked Sessions'),
          ),
          const SizedBox(height: 25),

          const Text(
            'My Availability',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          if (slots.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(25),
                child: Text('No availability slots yet.'),
              ),
            ),

          for (final slot in slots)
            slotCard(slot),
        ],
      ),
    );
  }
}