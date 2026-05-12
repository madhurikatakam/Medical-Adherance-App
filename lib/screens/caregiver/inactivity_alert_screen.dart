import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class InactivityAlertScreen extends StatelessWidget {
  final String elderName;
  final String lastActiveTime;

  const InactivityAlertScreen({
    super.key,
    required this.elderName,
    required this.lastActiveTime,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.red.shade900,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.warning_amber_rounded, size: 100, color: Colors.white)
                  .animate(onPlay: (controller) => controller.repeat(reverse: true))
                  .scale(duration: 1.seconds, begin: const Offset(1, 1), end: const Offset(1.2, 1.2)),
              
              const SizedBox(height: 48),
              
              const Text(
                'EMERGENCY ALERT',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 2),
              ).animate().fade().slideY(begin: 0.2),
              
              const SizedBox(height: 24),
              
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                ),
                child: Column(
                  children: [
                    Text(
                      'No activity detected from ${elderName}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 22),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Last Active: ${lastActiveTime}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 18),
                    ),
                  ],
                ),
              ).animate().fade(delay: 200.ms),
              
              const SizedBox(height: 64),
              
              ElevatedButton.icon(
                onPressed: () {
                  // In a real app, this would trigger a phone call intent
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Calling emergency contact...')));
                },
                icon: const Icon(Icons.phone, size: 32),
                label: const Text('Call Elder Now', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.red.shade900,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ).animate().fade(delay: 400.ms),
              
              const SizedBox(height: 16),
              
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context); // Dismiss alert
                },
                icon: const Icon(Icons.check_circle_outline, size: 24),
                label: const Text('I will check on them', style: TextStyle(fontSize: 18)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white, width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ).animate().fade(delay: 600.ms),
            ],
          ),
        ),
      ),
    );
  }
}
