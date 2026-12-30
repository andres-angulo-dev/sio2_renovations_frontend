import 'package:flutter/material.dart';
import '../utils/global_colors.dart';

/// Window telling the visitor why the message was not sent. It stays open until they
/// close it, so that they have time to read it and note the phone number.
class SendingErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback onClose;

  const SendingErrorWidget({
    super.key,
    required this.message,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24.0),
      elevation: 0.0,
      backgroundColor: Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480.0),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 56.0, color: Colors.red.shade900),
              const SizedBox(height: 16.0),
              Semantics(
                liveRegion: true, // Read aloud by screen readers as soon as it appears
                child: SelectableText( // The phone number can be copied
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16.0, height: 1.5, color: Colors.grey.shade800),
                ),
              ),
              const SizedBox(height: 24.0),
              Align(
                alignment: Alignment.bottomRight,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GlobalColors.fourthColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 20.0),
                  ),
                  onPressed: onClose,
                  child: const Text(
                    'Retour',
                    style: TextStyle(
                      color: GlobalColors.secondColor,
                      fontSize: 16.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
