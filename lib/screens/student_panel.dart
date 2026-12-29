import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
class StudentPanel extends StatefulWidget {
  final String token;

  const StudentPanel({
    super.key,
    required this.token,
  });

  @override
  State<StudentPanel> createState() => _StudentPanelState();
}

class _StudentPanelState extends State<StudentPanel> {
  List<dynamic> subjects = [];
  List<dynamic> slots = [];
  List<dynamic> reservations = [];

  String subjectId = '0';

  DateTime date = DateTime.now().add(
    const Duration(days: 1),
  );

  TimeOfDay start = const TimeOfDay(hour: 0, minute: 0);
  TimeOfDay end = const TimeOfDay(hour: 23, minute: 59);

  bool loading = true;
  bool searching = false;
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

  String slotTime(dynamic slot) {
    final begins = parseTime(slot['start_time']);
    final finishes = parseTime(slot['end_time']);

    final day = MaterialLocalizations.of(context)
        .formatMediumDate(begins);

    final from = TimeOfDay.fromDateTime(begins)
        .format(context);

    final to = TimeOfDay.fromDateTime(finishes)
        .format(context);

    return '$day • $from - $to';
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

      if (!mounted) return;

      if (catalog['success'] != true) {
        throw Exception('Catalog unavailable');
      }

      setState(() {
        subjects = catalog['subjects'];
      });

      await loadReservations();
      await searchSlots();

    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'Could not load student data';
        });
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }
  Future<void> loadReservations() async {
    final result = await ApiService.get(
      'reservations.php',
      token: widget.token,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        reservations = result['reservations'];
      });

      await NotificationService.syncBookings(
        reservations,
        role: 'student',
      );
    } else {
      throw Exception('Could not load reservations');
    }
  }

  Future<void> searchSlots() async {
    final from = DateTime(
      date.year,
      date.month,
      date.day,
      start.hour,
      start.minute,
    );

    final to = DateTime(
      date.year,
      date.month,
      date.day,
      end.hour,
      end.minute,
    );

    if (!to.isAfter(from)) {
      message('End time must be after start time');
      return;
    }

    setState(() => searching = true);

    try {
      final query = Uri(queryParameters: {
        'subject_id': subjectId,
        'start_time': databaseTime(from),
        'end_time': databaseTime(to),
      }).query;

      final result = await ApiService.get(
        'available_slots.php?$query',
        token: widget.token,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          slots = result['slots'];
        });
      } else {
        message(result['message'] ?? 'Search failed');
      }
    } catch (e) {
      if (mounted) {
        message('Could not search slots');
      }
    } finally {
      if (mounted) {
        setState(() => searching = false);
      }
    }
  }

  Future<void> manageReservation(
      dynamic slotId,
      String action,
      ) async {
    setState(() => busy = true);

    try {
      final result = await ApiService.post(
        'reservations.php',
        {
          'slot_id': slotId,
          'action': action,
        },
        token: widget.token,
      );

      if (!mounted) return;

      message(result['message'] ?? 'Request failed');

      if (result['success'] == true) {
        await loadReservations();

        if (mounted) {
          await searchSlots();
        }
      }
    } catch (e) {
      if (mounted) {
        message('Could not complete request');
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> reserveSlot(dynamic slot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm reservation'),

        content: Text(
          "${slot['subject_name']}\n\n"
              "Tutor: ${slot['tutor_name']}\n"
              "Room: ${slot['room_name']}\n"
              "${slotTime(slot)}\n"
              "Available seats: ${slot['remaining_capacity']}",
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),

          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reserve'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await manageReservation(slot['id'], 'book');
    }
  }

  Widget searchView() {
    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        const Text(
          'Find a study session',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 20),

        DropdownButtonFormField<String>(
          value: subjectId,
          isExpanded: true,

          decoration: const InputDecoration(
            labelText: 'Subject',
            border: OutlineInputBorder(),
          ),

          items: [
            const DropdownMenuItem(
              value: '0',
              child: Text('All subjects'),
            ),

            ...subjects.map((subject) {
              return DropdownMenuItem<String>(
                value: subject['id'].toString(),
                child: Text(subject['name']),
              );
            }),
          ],

          onChanged: (value) {
            setState(() => subjectId = value!);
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
              context: context,
              initialDate: date,
              firstDate: DateUtils.dateOnly(DateTime.now()),
              lastDate: DateTime(DateTime.now().year + 5),
            );

            if (selected != null && mounted) {
              setState(() => date = selected);
            }
          },
        ),

        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final selected = await showTimePicker(
                    context: context,
                    initialTime: start,
                  );

                  if (selected != null && mounted) {
                    setState(() => start = selected);
                  }
                },
                child: Text('From ${start.format(context)}'),
              ),
            ),

            const SizedBox(width: 8),

            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final selected = await showTimePicker(
                    context: context,
                    initialTime: end,
                  );

                  if (selected != null && mounted) {
                    setState(() => end = selected);
                  }
                },
                child: Text('To ${end.format(context)}'),
              ),
            ),
          ],
        ),

        const SizedBox(height: 15),

        FilledButton.icon(
          onPressed: searching || busy ? null : searchSlots,
          icon: const Icon(Icons.search),
          label: const Text('Search Available Slots'),
        ),

        const SizedBox(height: 25),

        if (searching)
          const Center(
            child: CircularProgressIndicator(),
          )
        else if (slots.isEmpty)
          const Center(
            child: Text('No available slots found.'),
          ),

        if (!searching)
          for (final slot in slots)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [
                    Text(
                      slot['subject_name'],
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text("Tutor: ${slot['tutor_name']}"),
                    Text(slotTime(slot)),
                    Text("Room: ${slot['room_name']}"),

                    Text(
                      "Seats available: "
                          "${slot['remaining_capacity']}",
                    ),

                    const SizedBox(height: 10),

                    FilledButton(
                      onPressed: busy
                          ? null
                          : () => reserveSlot(slot),

                      child: const Text('Reserve'),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget reservationCard(dynamic booking) {
    final cancellable =
        booking['status'] == 'booked' &&
            parseTime(booking['start_time']).isAfter(
              DateTime.now(),
            );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              booking['subject_name'],
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text("Tutor: ${booking['tutor_name']}"),
            Text(slotTime(booking)),
            Text("Room: ${booking['room_name']}"),
            Text("Status: ${booking['status']}"),

            if (cancellable)
              TextButton(
                onPressed: busy
                    ? null
                    : () => manageReservation(
                  booking['slot_id'],
                  'cancel',
                ),

                child: const Text('Cancel reservation'),
              ),
          ],
        ),
      ),
    );
  }

  Widget reservationsView() {
    final upcoming = reservations.where((booking) {
      return booking['status'] == 'booked' &&
          parseTime(booking['end_time']).isAfter(
            DateTime.now(),
          );
    }).toList();

    final history = reservations.where(
          (booking) => !upcoming.contains(booking),
    );

    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        const Text(
          'Upcoming Reservations',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),

        if (upcoming.isEmpty)
          const Padding(
            padding: EdgeInsets.all(15),
            child: Text('No upcoming reservations'),
          ),

        for (final booking in upcoming)
          reservationCard(booking),

        const SizedBox(height: 25),

        const Text(
          'Reservation History',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),

        if (history.isEmpty)
          const Padding(
            padding: EdgeInsets.all(15),
            child: Text('No previous reservations'),
          ),

        for (final booking in history)
          reservationCard(booking),
      ],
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

    return DefaultTabController(
      length: 2,

      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.search),
                text: 'Find Slots',
              ),
              Tab(
                icon: Icon(Icons.calendar_month),
                text: 'My Reservations',
              ),
            ],
          ),

          Expanded(
            child: TabBarView(
              children: [
                searchView(),
                reservationsView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}