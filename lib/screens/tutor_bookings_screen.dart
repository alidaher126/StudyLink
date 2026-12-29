import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
class TutorBookingsScreen extends StatefulWidget {
  final String token;

  const TutorBookingsScreen({
    super.key,
    required this.token,
  });

  @override
  State<TutorBookingsScreen> createState() =>
      _TutorBookingsScreenState();
}

class _TutorBookingsScreenState
    extends State<TutorBookingsScreen> {
  late Future<List<dynamic>> bookings;

  @override
  void initState() {
    super.initState();
    bookings = loadBookings();
  }
  Future<List<dynamic>> loadBookings() async {
    final result = await ApiService.get(
      'tutor_bookings.php',
      token: widget.token,
    );

    if (result['success'] == true) {
      final List<dynamic> items = result['bookings'];

      await NotificationService.syncBookings(
        items,
        role: 'tutor',
      );

      return items;
    }

    throw Exception('Could not load bookings');
  }

  DateTime parseTime(String value) {
    return DateTime.parse(
      '${value.replaceFirst(' ', 'T')}Z',
    ).toLocal();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F5F7),

      appBar: AppBar(
        title: const Text('Booked Sessions'),

        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                bookings = loadBookings();
              });
            },
          ),
        ],
      ),

      body: FutureBuilder<List<dynamic>>(
        future: bookings,

        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Could not load booked sessions'),
            );
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return const Center(
              child: Text('No booked sessions yet'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,

            itemBuilder: (context, index) {
              final item = items[index];

              final start = parseTime(
                item['start_time'],
              );

              final end = parseTime(
                item['end_time'],
              );

              final date = MaterialLocalizations.of(context)
                  .formatMediumDate(start);

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [
                      Text(
                        item['subject_name'],
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        "Student: ${item['student_name']}",
                      ),

                      Text("Room: ${item['room_name']}"),

                      Text(date),

                      Text(
                        '${TimeOfDay.fromDateTime(start).format(context)}'
                            ' - '
                            '${TimeOfDay.fromDateTime(end).format(context)}',
                      ),

                      Text("Status: ${item['status']}"),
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
}