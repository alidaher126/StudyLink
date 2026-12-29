import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AdminPanel extends StatefulWidget {
  final String token;

  const AdminPanel({
    super.key,
    required this.token,
  });

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  late Future<Map<String, dynamic>> adminData;

  String search = '';

  @override
  void initState() {
    super.initState();
    adminData = loadData();
  }

  Future<Map<String, dynamic>> loadData() async {
    final result = await ApiService.get(
      'admin_data.php',
      token: widget.token,
    );

    if (result['success'] != true) {
      throw Exception('Could not load admin data');
    }

    return result;
  }

  int number(dynamic value) {
    return int.tryParse(value.toString()) ?? 0;
  }

  DateTime parseTime(String value) {
    return DateTime.parse(
      '${value.replaceFirst(' ', 'T')}Z',
    ).toLocal();
  }

  String formatSlot(dynamic slot) {
    final start = parseTime(slot['start_time']);
    final end = parseTime(slot['end_time']);

    final date = MaterialLocalizations.of(context)
        .formatMediumDate(start);

    return '$date\n'
        '${TimeOfDay.fromDateTime(start).format(context)}'
        ' - '
        '${TimeOfDay.fromDateTime(end).format(context)}';
  }

  Widget tutorDirectory(
      List<dynamic> tutors,
      List<dynamic> slots,
      ) {
    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        const Text(
          'Peer Tutor Directory',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 15),

        if (tutors.isEmpty)
          const Text('No tutors registered.'),

        for (final tutor in tutors)
          Card(
            child: ExpansionTile(
              leading: const CircleAvatar(
                child: Icon(Icons.person),
              ),

              title: Text(tutor['full_name']),

              subtitle: Text(
                tutor['subjects'].toString().isEmpty
                    ? 'No subjects declared'
                    : tutor['subjects'],
              ),

              children: [
                for (final slot in slots.where(
                      (slot) =>
                  slot['tutor_id'].toString() ==
                      tutor['id'].toString(),
                ))
                  ListTile(
                    title: Text(slot['subject_name']),

                    subtitle: Text(
                      "${formatSlot(slot)}\n"
                          "Room: ${slot['room_name']}\n"
                          "Reservations: ${slot['booked_count']}"
                          "/${slot['capacity']}\n"
                          "Status: ${slot['status']}",
                    ),
                  ),

                if (!slots.any(
                      (slot) =>
                  slot['tutor_id'].toString() ==
                      tutor['id'].toString(),
                ))
                  const ListTile(
                    title: Text('No availability slots'),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget reservationHistory(
      List<dynamic> reservations,
      ) {
    final filtered = reservations.where((booking) {
      final text = [
        booking['student_name'],
        booking['tutor_name'],
        booking['subject_name'],
        booking['room_name'],
        formatSlot(booking),
        booking['status'],
      ].join(' ').toLowerCase();

      return text.contains(search.toLowerCase());
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        const Text(
          'Reservation History',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 15),

        TextField(
          onChanged: (value) {
            setState(() => search = value);
          },

          decoration: const InputDecoration(
            labelText: 'Search subject, student or room',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 15),

        if (filtered.isEmpty)
          const Text('No matching reservations'),

        for (final booking in filtered)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),

              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,

                children: [
                  Text(
                    booking['subject_name'],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    "Student: ${booking['student_name']}",
                  ),

                  Text(
                    "Tutor: ${booking['tutor_name']}",
                  ),

                  Text("Room: ${booking['room_name']}"),

                  Text(formatSlot(booking)),

                  Text(
                    booking['status'] == 'cancelled'
                        ? 'Status: Cancelled'
                        : parseTime(booking['end_time'])
                        .isAfter(DateTime.now())
                        ? 'Status: Active'
                        : 'Status: Past session',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget analytics(List<dynamic> helpers) {
    int maxTotal = 1;

    for (final helper in helpers) {
      final total =
          number(helper['completed_count']) +
              number(helper['upcoming_count']);

      if (total > maxTotal) {
        maxTotal = total;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        const Text(
          'Top Helpers',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        const Text(
          'Past booked sessions and active reservations',
        ),

        const SizedBox(height: 20),

        const Wrap(
          spacing: 15,
          runSpacing: 8,

          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.square, color: Colors.teal),
                SizedBox(width: 5),
                Text('Past'),
              ],
            ),

            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.square, color: Colors.orange),
                SizedBox(width: 5),
                Text('Upcoming'),
              ],
            ),
          ],
        ),

        const SizedBox(height: 20),

        if (helpers.isEmpty)
          const Text('No tutors available'),

        for (final helper in helpers)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),

              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,

                children: [
                  Text(
                    helper['tutor_name'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(height: 10),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      return ClipRRect(
                        borderRadius:
                        BorderRadius.circular(8),

                        child: Container(
                          height: 25,
                          color: Colors.grey.shade300,

                          child: Row(
                            children: [
                              Container(
                                width: constraints.maxWidth *
                                    number(
                                      helper['completed_count'],
                                    ) / maxTotal,

                                color: Colors.teal,
                              ),

                              Container(
                                width: constraints.maxWidth *
                                    number(
                                      helper['upcoming_count'],
                                    ) / maxTotal,

                                color: Colors.orange,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 8),

                  Text(
                    "Past: ${helper['completed_count']}  |  "
                        "Upcoming: ${helper['upcoming_count']}",
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: adminData,

      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,

              children: [
                const Text('Could not load admin data'),

                FilledButton(
                  onPressed: () {
                    setState(() {
                      adminData = loadData();
                    });
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final data = snapshot.data!;

        return DefaultTabController(
          length: 3,

          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(
                    icon: Icon(Icons.people),
                    text: 'Tutors',
                  ),

                  Tab(
                    icon: Icon(Icons.history),
                    text: 'Reservations',
                  ),

                  Tab(
                    icon: Icon(Icons.bar_chart),
                    text: 'Charts',
                  ),
                ],
              ),

              Expanded(
                child: TabBarView(
                  children: [
                    tutorDirectory(
                      data['tutors'],
                      data['slots'],
                    ),

                    reservationHistory(
                      data['reservations'],
                    ),

                    analytics(
                      data['top_helpers'],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}