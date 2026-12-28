import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CaptchaWidget extends StatefulWidget {
  final String purpose;
  final TextEditingController answerController;
  final ValueChanged<String?> onIdChanged;

  const CaptchaWidget({
    super.key,
    required this.purpose,
    required this.answerController,
    required this.onIdChanged,
  });

  @override
  State<CaptchaWidget> createState() => CaptchaWidgetState();
}

class CaptchaWidgetState extends State<CaptchaWidget> {
  Uint8List? imageBytes;
  bool loading = false;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    setState(() {
      loading = true;
      failed = false;
      imageBytes = null;
    });

    widget.answerController.clear();
    widget.onIdChanged(null);

    try {
      final data = await ApiService.get(
        'captcha.php?purpose=${widget.purpose}',
      );

      if (!mounted) return;

      if (data['success'] == true) {
        widget.onIdChanged(data['captcha_id']);

        setState(() {
          imageBytes = base64Decode(data['image']);
          loading = false;
        });
      } else {
        throw Exception('CAPTCHA failed');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const CircularProgressIndicator()
            else if (imageBytes != null)
              Image.memory(imageBytes!, height: 65)
            else if (failed)
                const Text('Could not load CAPTCHA'),

            IconButton(
              onPressed: loading ? null : refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: widget.answerController,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Enter CAPTCHA',
            prefixIcon: Icon(Icons.security),
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}