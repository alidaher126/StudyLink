import 'package:flutter/material.dart';
import 'register_screen.dart';
import 'dashboard_screen.dart';
import '../widgets/captcha_widget.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final captchaController = TextEditingController();

  final captchaKey = GlobalKey<CaptchaWidgetState>();

  String? captchaId;
  bool hidePassword = true;
  bool loading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    captchaController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> login() async {
    if (emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty ||
        captchaController.text.trim().isEmpty ||
        captchaId == null) {
      showMessage('Please fill in all fields');
      return;
    }

    setState(() {
      loading = true;
    });

    bool signedIn = false;

    try {
      final data = await ApiService.post('login.php', {
        'email': emailController.text.trim(),
        'password': passwordController.text,
        'captcha_id': captchaId,
        'captcha_answer': captchaController.text.trim(),
      });

      if (!mounted) return;

      if (data['success'] == true) {
        final token = data['token'] as String;

        final user = Map<String, dynamic>.from(
          data['user'],
        );

        await SessionService.saveToken(token);

        if (!mounted) return;

        signedIn = true;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardScreen(
              user: user,
              token: token,
            ),
          ),
              (route) => false,
        );
      } else {
        showMessage(data['message'] ?? 'Login failed');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Could not complete login');
      }
    } finally {
      if (mounted && !signedIn) {
        setState(() {
          loading = false;
        });

        captchaKey.currentState?.refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F5F7),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.school_rounded,
                    size: 80,
                    color: Color(0xFF155E75),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'StudyLink',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF155E75),
                    ),
                  ),

                  const Text(
                    'Learn together. Grow together.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 40),

                  const Text(
                    'Welcome back',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 20),

                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: passwordController,
                    obscureText: hidePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          hidePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            hidePassword = !hidePassword;
                          });
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  CaptchaWidget(
                    key: captchaKey,
                    purpose: 'login',
                    answerController: captchaController,
                    onIdChanged: (id) {
                      captchaId = id;
                    },
                  ),

                  const SizedBox(height: 20),

                  FilledButton(
                    onPressed: loading ? null : login,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 54),
                    ),
                    child: loading
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                        : const Text('Sign in'),
                  ),

                  const SizedBox(height: 15),

                  TextButton(
                    onPressed: loading
                        ? null
                        : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                          const RegisterScreen(),
                        ),
                      );

                      if (mounted) {
                        captchaKey.currentState?.refresh();
                      }
                    },
                    child: const Text(
                      "Don't have an account? Register",
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}