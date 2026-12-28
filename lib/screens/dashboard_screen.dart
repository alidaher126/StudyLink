import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import 'login_screen.dart';
import 'tutor_panel.dart';
import 'student_panel.dart';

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
    Widget panel;

    if (role == 'tutor') {
      panelTitle = 'Tutor Panel';

      panel = TutorPanel(
        token: widget.token,
        userName: widget.user['name'].toString(),
      );

    } else if (role == 'student') {
      panelTitle = 'Student Panel';

      panel = StudentPanel(
        token: widget.token,
      );

    } else {
      panelTitle = 'Admin Panel';

      panel = Center(
        child: Text(
          "Welcome, ${widget.user['name']}",
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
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

      body: panel,
    );
  }
}