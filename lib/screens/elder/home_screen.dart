import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/activity_tracker.dart';
import '../../models/adherence_model.dart';
import 'fullscreen_reminder.dart';

class ElderHomeScreen extends StatefulWidget {
  const ElderHomeScreen({super.key});

  @override
  State<ElderHomeScreen> createState() => _ElderHomeScreenState();
}

class _ElderHomeScreenState extends State<ElderHomeScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();

  @override
  void initState() {
    super.initState();
    // Intentionally left blank, initialization happens on button press now
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authService = Provider.of<AuthService>(context, listen: false);
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      if (authService.currentUser != null) {
        await firestoreService.generateDailyAdherenceIfNeeded(authService.currentUser!.id);
        firestoreService.checkMissedDoses(authService.currentUser!.id);
        ActivityTracker().updateActivity(authService.currentUser!.id);
      }
    });
  }

  // _initializeSpeech removed since it's handled in _listenForConfirmation

  void _listenForConfirmation(Adherence adherence, FirestoreService fs) async {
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

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Listening... Say "Yes" or "Taken".')));
    }

    _speech.listen(
      onResult: (val) async {
        if (val.recognizedWords.toLowerCase().contains('yes') || val.recognizedWords.toLowerCase().contains('taken')) {
          _speech.stop();
          await fs.markDoseTaken(adherence.id, adherence.medicineId);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${adherence.medicineName} marked as taken.')));
          }
        }
      },
      listenFor: const Duration(seconds: 10),
      cancelOnError: true,
      partialResults: true,
    );

    Future.delayed(const Duration(seconds: 10), () {
      _speech.stop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final firestoreService = Provider.of<FirestoreService>(context);
    final user = authService.currentUser;

    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final Uri telUri = Uri(scheme: 'tel', path: '1234567890');
          if (await canLaunchUrl(telUri)) {
            await launchUrl(telUri);
          } else {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to launch dialer.')));
            }
          }
        },
        backgroundColor: Colors.red,
        icon: const Icon(Icons.emergency, color: Colors.white),
        label: const Text('SOS / Caregiver', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: StreamBuilder<List<Adherence>>(
          stream: firestoreService.getTodayAdherence(user.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 48),
                      const SizedBox(height: 16),
                      const Text('Database Index Required', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red)),
                      const SizedBox(height: 8),
                      SelectableText(
                        '${snapshot.error}',
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            final adherences = snapshot.data ?? [];
            
            // Calculate Progress
            int total = adherences.length;
            int taken = adherences.where((a) => a.status == 'taken').length;
            double percent = total > 0 ? (taken / total) : 1.0;

            // Find Next Medicine
            Adherence? nextMedicine;
            try {
              nextMedicine = adherences.firstWhere((a) => a.status == 'pending');
            } catch (e) {
              nextMedicine = null;
            }

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Good Morning,',
                                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                                  ),
                                  Text(
                                    user.name.split(' ').first,
                                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.teal),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Progress Ring
                            CircularPercentIndicator(
                              radius: 40.0,
                              lineWidth: 8.0,
                              animation: true,
                              percent: percent,
                              center: Text(
                                "${(percent * 100).toInt()}%",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.0),
                              ),
                              circularStrokeCap: CircularStrokeCap.round,
                              progressColor: Colors.teal,
                              backgroundColor: Colors.teal.shade100,
                            ).animate().scale(duration: 500.ms),
                          ],
                        ),
                        const SizedBox(height: 32),
                        
                        // Next Medicine Card
                        const Text('Next Medicine', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        if (nextMedicine != null)
                          _buildNextMedicineCard(nextMedicine, firestoreService)
                        else
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(24.0),
                              child: Center(child: Text('No more medicines for today! 🎉', style: TextStyle(fontSize: 18))),
                            ),
                          ),

                        const SizedBox(height: 32),
                        const Text('Today\'s Schedule', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                
                // Timeline
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        return _buildTimelineItem(adherences[index]);
                      },
                      childCount: adherences.length,
                    ),
                  ),
                ),
                
                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildNextMedicineCard(Adherence adherence, FirestoreService fs) {
    return GestureDetector(
      onTap: () {
        // Trigger fullscreen reminder manually for testing phase
        Navigator.push(context, MaterialPageRoute(builder: (_) => FullscreenReminderScreen(adherence: adherence)));
      },
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.teal.shade400, Colors.teal.shade700],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.teal.withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            )
          ]
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Icon(Icons.medication, color: Colors.white, size: 40),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    adherence.scheduledTime,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              adherence.medicineName,
              style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Take after food', // In a real app, this comes from Medicine details
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => fs.markDoseTaken(adherence.id, adherence.medicineId),
                    icon: const Icon(Icons.check, color: Colors.teal),
                    label: const Text('Taken', style: TextStyle(color: Colors.teal, fontSize: 18, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.mic, color: Colors.white, size: 32),
                    onPressed: () => _listenForConfirmation(adherence, fs),
                    tooltip: 'Confirm by Voice',
                  ),
                )
              ],
            )
          ],
        ),
      ).animate().fade().slideY(begin: 0.1),
    );
  }

  Widget _buildTimelineItem(Adherence adherence) {
    Color dotColor;
    IconData icon;

    if (adherence.status == 'taken') {
      dotColor = Colors.green;
      icon = Icons.check_circle;
    } else if (adherence.status == 'missed') {
      dotColor = Colors.red;
      icon = Icons.cancel;
    } else {
      dotColor = Colors.orange;
      icon = Icons.schedule;
    }

    return IntrinsicHeight(
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              adherence.scheduledTime,
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700, fontSize: 16),
            ),
          ),
          Column(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
              Expanded(
                child: Container(
                  width: 2,
                  color: Colors.grey.shade300,
                ),
              )
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Card(
              margin: const EdgeInsets.only(bottom: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                leading: Icon(icon, color: dotColor, size: 32),
                title: Text(adherence.medicineName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                subtitle: Text('Status: ${adherence.status.toUpperCase()}'),
              ),
            ),
          )
        ],
      ),
    );
  }
}
