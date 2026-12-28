import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});

  @override
  State<SessionScreen> createState() =>
      _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late Future<Widget> destination;

  @override
  void initState() {
    super.initState();
    destination = restoreSession();
  }

  Future<Widget> restoreSession() async {
    final token = await SessionService.getToken();

    if (token == null || token.isEmpty) {
      return const LoginScreen();
    }

    final data = await ApiService.get(
      'session.php',
      token: token,
    );

    if (data['success'] == true) {
      return DashboardScreen(
        user: Map<String, dynamic>.from(data['user']),
        token: token,
      );
    }

    if (data['_status'] == 401) {
      await SessionService.clearToken();
      return const LoginScreen();
    }

    throw Exception('Could not verify session');
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: destination,

      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return snapshot.data!;
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Could not connect to StudyLink'),
                  const SizedBox(height: 15),

                  FilledButton(
                    onPressed: () {
                      setState(() {
                        destination = restoreSession();
                      });
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}