import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/captcha_widget.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final formKey = GlobalKey<FormState>();
  final captchaKey = GlobalKey<CaptchaWidgetState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  final captchaController = TextEditingController();
  final codeController = TextEditingController();

  String role = 'student';
  String? captchaId;

  bool loading = false;
  bool codeSent = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    captchaController.dispose();
    codeController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> sendCode() async {
    if (!formKey.currentState!.validate()) return;

    if (captchaId == null ||
        captchaController.text.trim().isEmpty) {
      showMessage('Please complete the CAPTCHA');
      return;
    }

    setState(() => loading = true);

    try {
      final data = await ApiService.post('send_code.php', {
        'email': emailController.text.trim(),
        'captcha_id': captchaId,
        'captcha_answer': captchaController.text.trim(),
      });

      if (!mounted) return;

      if (data['success'] == true) {
        setState(() => codeSent = true);
        showMessage('Verification code sent to your email');
      } else {
        showMessage(data['message'] ?? 'Could not send code');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Could not connect to server');
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);

        if (!codeSent) {
          captchaKey.currentState?.refresh();
        }
      }
    }
  }

  Future<void> register() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final data = await ApiService.post('register.php', {
        'full_name': nameController.text.trim(),
        'email': emailController.text.trim(),
        'password': passwordController.text,
        'role': role,
        'code': codeController.text.trim(),
      });

      if (!mounted) return;

      if (data['success'] == true) {
        showMessage('Account created successfully!');
        Navigator.pop(context);
      } else {
        showMessage(data['message'] ?? 'Registration failed');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Could not connect to server');
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Widget field(
      TextEditingController controller,
      String label,
      IconData icon, {
        bool obscure = false,
        bool readOnly = false,
        TextInputType keyboardType = TextInputType.text,
        String? Function(String?)? validator,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        readOnly: readOnly,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F5F7),

      appBar: AppBar(
        title: const Text('Create Account'),
      ),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: ConstrainedBox(
              constraints:
              const BoxConstraints(maxWidth: 420),

              child: Form(
                key: formKey,

                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.stretch,

                  children: [
                    const Icon(
                      Icons.person_add_rounded,
                      size: 65,
                      color: Color(0xFF155E75),
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      'Join StudyLink',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 30),

                    field(
                      nameController,
                      'Full Name',
                      Icons.person_outline,
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty) {
                          return 'Enter your name';
                        }
                        return null;
                      },
                    ),

                    field(
                      emailController,
                      'Email',
                      Icons.email_outlined,
                      readOnly: codeSent || loading,
                      keyboardType:
                      TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null ||
                            !RegExp(
                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                            ).hasMatch(value.trim())) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),

                    field(
                      passwordController,
                      'Password',
                      Icons.lock_outline,
                      obscure: true,
                      validator: (value) {
                        if (value == null ||
                            value.length < 8) {
                          return 'Use at least 8 characters';
                        }
                        return null;
                      },
                    ),

                    field(
                      confirmController,
                      'Confirm Password',
                      Icons.lock_outline,
                      obscure: true,
                      validator: (value) {
                        if (value !=
                            passwordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),

                    DropdownButtonFormField<String>(
                      value: role,

                      decoration: const InputDecoration(
                        labelText: 'Account Type',
                        border: OutlineInputBorder(),
                      ),

                      items: const [
                        DropdownMenuItem(
                          value: 'student',
                          child: Text('Student'),
                        ),
                        DropdownMenuItem(
                          value: 'tutor',
                          child: Text('Peer Tutor'),
                        ),
                      ],

                      onChanged: loading
                          ? null
                          : (value) {
                        setState(() {
                          role = value!;
                        });
                      },
                    ),

                    const SizedBox(height: 20),

                    if (!codeSent)
                      CaptchaWidget(
                        key: captchaKey,
                        purpose: 'register',
                        answerController: captchaController,
                        onIdChanged: (id) {
                          captchaId = id;
                        },
                      ),

                    if (codeSent) ...[
                      Text(
                        'Enter the code sent to '
                            '${emailController.text}',
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 15),

                      field(
                        codeController,
                        'Verification Code',
                        Icons.verified_user_outlined,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null ||
                              !RegExp(r'^\d{6}$')
                                  .hasMatch(value.trim())) {
                            return 'Enter the 6-digit code';
                          }
                          return null;
                        },
                      ),
                    ],

                    const SizedBox(height: 20),

                    FilledButton(
                      onPressed: loading
                          ? null
                          : codeSent
                          ? register
                          : sendCode,

                      style: FilledButton.styleFrom(
                        minimumSize:
                        const Size(double.infinity, 54),
                      ),

                      child: loading
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child:
                        CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                          : Text(
                        codeSent
                            ? 'Create Account'
                            : 'Send Verification Code',
                      ),
                    ),

                    if (codeSent)
                      TextButton(
                        onPressed: loading
                            ? null
                            : () {
                          setState(() {
                            codeSent = false;
                            captchaId = null;
                            codeController.clear();
                          });
                        },

                        child: const Text(
                          'Change email or resend code',
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}