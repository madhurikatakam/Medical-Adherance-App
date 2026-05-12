import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart'; // For AuthWrapper
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkFirstTime();
  }

  Future<void> _checkFirstTime() async {
    // Wait for the animation to play
    await Future.delayed(const Duration(seconds: 3));

    final prefs = await SharedPreferences.getInstance();
    final hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;

    if (!mounted) return;

    if (hasSeenOnboarding) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AuthWrapper()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal.shade50,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon with heartbeat animation
            const Icon(
              Icons.medication,
              size: 100,
              color: Colors.teal,
            )
                .animate(onPlay: (controller) => controller.repeat(reverse: true))
                .scale(duration: 600.ms, begin: const Offset(1, 1), end: const Offset(1.2, 1.2))
                .tint(color: Colors.tealAccent, duration: 600.ms),
            
            const SizedBox(height: 24),
            
            // App Name
            const Text(
              'MedApp',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Colors.teal,
              ),
            ).animate().fade(duration: 800.ms).slideY(begin: 0.5, end: 0),
            
            const SizedBox(height: 8),
            
            // Tagline
            const Text(
              'Your Smart Medication Companion',
              style: TextStyle(
                fontSize: 16,
                color: Colors.teal,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.2,
              ),
            ).animate().fade(delay: 400.ms, duration: 800.ms),
          ],
        ),
      ),
    );
  }
}
