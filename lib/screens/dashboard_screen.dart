import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import 'login_screen.dart';
import 'tutor_panel.dart';

class DashboardScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final String token;

  const DashboardScreen({
    super.key,
    required this.user,
    required this.token,
  });

  @override
  State<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState
    extends State<DashboardScreen> {
  bool loading = false;

  Future<void> logout() async {
    setState(() => loading = true);

    try {
      final data = await ApiService.post(
        'logout.php',
        {},
        token: widget.token,
      );

      if (data['success'] == true ||
          data['_status'] == 401) {
        await SessionService.clearToken();

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const LoginScreen(),
          ),
              (route) => false,
        );
      } else {
        throw Exception('Logout failed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not log out. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.user['role'];

    String panelTitle;

    if (role == 'admin') {
      panelTitle = 'Admin Panel';
    } else if (role == 'tutor') {
      panelTitle = 'Tutor Panel';
    } else {
      panelTitle = 'Student Panel';
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F5F7),

      appBar: AppBar(
        title: Text(panelTitle),
        actions: [
          IconButton(
            onPressed: loading ? null : logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
          ),
        ],
      ),

      body: role == 'tutor'
          ? TutorPanel(
        token: widget.token,
        userName: widget.user['name'].toString(),
      )
          : Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment:
            MainAxisAlignment.center,

            children: [
              const Icon(
                Icons.school,
                size: 80,
                color: Color(0xFF155E75),
              ),

              const SizedBox(height: 20),

              Text(
                "Welcome, ${widget.user['name']}",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                panelTitle,
                style: const TextStyle(fontSize: 19),
              ),
            ],
          ),
        ),
      ),
    );
  }
}