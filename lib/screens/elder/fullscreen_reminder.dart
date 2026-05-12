import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../models/adherence_model.dart';
import '../../services/firestore_service.dart';
import 'package:permission_handler/permission_handler.dart';

class FullscreenReminderScreen extends StatefulWidget {
  final Adherence adherence;
  const FullscreenReminderScreen({super.key, required this.adherence});

  @override
  State<FullscreenReminderScreen> createState() => _FullscreenReminderScreenState();
}

class _FullscreenReminderScreenState extends State<FullscreenReminderScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    // Intentionally left blank, initialization happens on button press now
  }

  void _listenForConfirmation(FirestoreService fs) async {
    var status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Microphone permission required.')));
      return;
    }

    bool available = await _speech.initialize(
      onError: (val) => print('Speech onError: $val'),
      onStatus: (val) => print('Speech onStatus: $val'),
    );

    if (!available) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Voice recognition not available on this device.')));
      return;
    }

    setState(() => _isListening = true);

    _speech.listen(
      onResult: (val) async {
        if (val.recognizedWords.toLowerCase().contains('yes') || val.recognizedWords.toLowerCase().contains('taken')) {
          _speech.stop();
          await fs.markDoseTaken(widget.adherence.id, widget.adherence.medicineId);
          if (mounted) {
            Navigator.pop(context); // Close reminder
          }
        }
      },
      listenFor: const Duration(seconds: 10),
      cancelOnError: true,
      partialResults: true,
    );

    Future.delayed(const Duration(seconds: 10), () {
      if (mounted) setState(() => _isListening = false);
      _speech.stop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final fs = Provider.of<FirestoreService>(context, listen: false);

    return Scaffold(
      backgroundColor: Colors.teal.shade900,
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Background Pulse
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.tealAccent.withOpacity(0.1),
              ),
            )
                .animate(onPlay: (controller) => controller.repeat(reverse: true))
                .scale(duration: 2.seconds, begin: const Offset(1, 1), end: const Offset(2.5, 2.5))
                .fade(begin: 0.5, end: 0),
            
            Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.alarm, size: 80, color: Colors.white)
                      .animate(onPlay: (controller) => controller.repeat(reverse: true))
                      .shake(duration: 500.ms),
                  const SizedBox(height: 40),
                  const Text(
                    'Time to take medicine!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.tealAccent, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.adherence.medicineName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Scheduled for ${widget.adherence.scheduledTime}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 20),
                  ),
                  const SizedBox(height: 64),
                  
                  // Taken Button
                  ElevatedButton.icon(
                    onPressed: () async {
                      await fs.markDoseTaken(widget.adherence.id, widget.adherence.medicineId);
                      if (context.mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.check_circle, size: 32),
                    label: const Text('Taken', style: TextStyle(fontSize: 24)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.greenAccent,
                      foregroundColor: Colors.green.shade900,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Voice Confirm
                  OutlinedButton.icon(
                    onPressed: () => _listenForConfirmation(fs),
                    icon: Icon(_isListening ? Icons.mic : Icons.mic_none, size: 32),
                    label: Text(_isListening ? 'Listening...' : 'Voice Confirm', style: const TextStyle(fontSize: 20)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white, width: 2),
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Snooze
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context); // Just dismiss for now
                    },
                    icon: const Icon(Icons.snooze, color: Colors.white70),
                    label: const Text('Snooze for 10 mins', style: TextStyle(color: Colors.white70, fontSize: 18)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
