import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../models/medicine_model.dart';
import '../../models/adherence_model.dart';
import '../../services/activity_tracker.dart';
import '../chatbot/chatbot_screen.dart'; 
import '../elder/adherence_history_screen.dart';
import 'inactivity_alert_screen.dart';
import 'stock_tracking_screen.dart';
import '../elder/add_medicine_screen.dart';
import '../../main.dart';

class CaregiverDashboardScreen extends StatelessWidget {
  const CaregiverDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    final user = authService.currentUser;

    if (user == null || user.linkedUserId == null) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.link_off, size: 80, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              const Text('Not linked to any elder', style: TextStyle(fontSize: 20, color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    final elderId = user.linkedUserId!;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Caregiver Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle),
            tooltip: 'Add Medicine',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddMedicineScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month),
            tooltip: 'Adherence Calendar',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdherenceHistoryScreen(elderId: elderId))),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await authService.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthWrapper()), 
                  (route) => false
                );
              }
            },
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatbotScreen())),
        icon: const Icon(Icons.auto_awesome, color: Colors.white),
        label: const Text('Ask AI Assistant', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.teal,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildElderProfileBanner(context, elderId),
            const SizedBox(height: 24),
            _buildInactivityAlertBanner(context, elderId),
            const SizedBox(height: 24),
            const Text("Today's Status", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
            const SizedBox(height: 16),
            _buildLiveStatusGrid(context, firestoreService, elderId),
            const SizedBox(height: 32),
            const Text('Weekly Overview', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
            const SizedBox(height: 16),
            _buildChartsSection(firestoreService, elderId),
          ],
        ),
      ),
    );
  }

  Widget _buildElderProfileBanner(BuildContext context, String elderId) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.teal.shade700, Colors.teal.shade400]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.teal.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: StreamBuilder<DateTime?>(
        stream: ActivityTracker().getLastActive(elderId),
        builder: (context, snapshot) {
          String status = "Offline";
          Color statusColor = Colors.redAccent;
          String lastSeen = "Unknown";

          if (snapshot.hasData && snapshot.data != null) {
            final diff = DateTime.now().difference(snapshot.data!);
            if (diff.inMinutes < 15) {
              status = "Active Now";
              statusColor = Colors.greenAccent;
            } else if (diff.inHours < 1) {
              status = "Away (${diff.inMinutes}m ago)";
              statusColor = Colors.orangeAccent;
            } else {
              status = "Offline";
              lastSeen = "${diff.inHours}h ago";
            }
          }

          return Row(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: Colors.white.withOpacity(0.2),
                child: const Icon(Icons.elderly, size: 40, color: Colors.white),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Elder User', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(width: 12, height: 12, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Text(status, style: const TextStyle(color: Colors.white70, fontSize: 16)),
                      ],
                    )
                  ],
                ),
              )
            ],
          );
        },
      ),
    ).animate().fade().slideY(begin: -0.1);
  }

  Widget _buildInactivityAlertBanner(BuildContext context, String elderId) {
    return StreamBuilder<DateTime?>(
      stream: ActivityTracker().getLastActive(elderId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) return const SizedBox.shrink();
        
        final diff = DateTime.now().difference(snapshot.data!);
        if (diff.inHours < 6) return const SizedBox.shrink(); // Alert only if > 6 hours

        return GestureDetector(
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => InactivityAlertScreen(elderName: "Elder", lastActiveTime: "${diff.inHours} hours ago")));
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade100,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red, width: 2),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 32),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Inactivity Detected', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 18)),
                      Text('Tap here to check on them immediately.', style: TextStyle(color: Colors.red, fontSize: 14)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: Colors.red),
              ],
            ),
          ).animate(onPlay: (controller) => controller.repeat(reverse: true)).fade(begin: 0.5, end: 1.0),
        );
      },
    );
  }

  Widget _buildLiveStatusGrid(BuildContext context, FirestoreService fs, String elderId) {
    return StreamBuilder<List<Adherence>>(
      stream: fs.getTodayAdherence(elderId),
      builder: (context, adherenceSnapshot) {
        return StreamBuilder<List<Medicine>>(
          stream: fs.getMedicines(elderId),
          builder: (context, medicineSnapshot) {
            int taken = 0;
            int missed = 0;
            int lowStock = 0;

            if (adherenceSnapshot.hasData) {
              taken = adherenceSnapshot.data!.where((a) => a.status == 'taken').length;
              missed = adherenceSnapshot.data!.where((a) => a.status == 'missed').length;
            }

            if (medicineSnapshot.hasData) {
              lowStock = medicineSnapshot.data!.where((m) => m.stock < 10).length;
            }

            return GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: [
                _buildStatusCard('Taken Today', '$taken', Icons.check_circle, Colors.green),
                _buildStatusCard('Missed Doses', '$missed', Icons.cancel, Colors.red, isAlert: missed > 0),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StockTrackingScreen(elderId: elderId))),
                  child: _buildStatusCard('Low Stock', '$lowStock', Icons.inventory, Colors.orange, isAlert: lowStock > 0),
                ),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StockTrackingScreen(elderId: elderId))),
                  child: _buildStatusCard('Total Meds', '${medicineSnapshot.data?.length ?? 0}', Icons.medication, Colors.blue),
                ),
              ],
            ).animate().fade().slideY(begin: 0.1);
          }
        );
      }
    );
  }

  Widget _buildStatusCard(String title, String value, IconData icon, Color color, {bool isAlert = false}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: isAlert ? Border.all(color: color, width: 2) : Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 28),
              if (isAlert) const Icon(Icons.error, color: Colors.red, size: 20),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
              Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildChartsSection(FirestoreService fs, String elderId) {
    return StreamBuilder<List<Adherence>>(
      stream: fs.getMonthlyAdherence(elderId, DateTime.now()),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Padding(padding: const EdgeInsets.all(16.0), child: Text('Database Error: ${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.red))));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final adherences = snapshot.data!;
        
        // Group last 7 days
        List<double> dailyAdherence = [];
        List<BarChartGroupData> barGroups = [];
        DateTime now = DateTime.now();

        for (int i = 6; i >= 0; i--) {
          DateTime day = DateTime(now.year, now.month, now.day - i);
          var dayRecords = adherences.where((a) => a.date.year == day.year && a.date.month == day.month && a.date.day == day.day).toList();
          
          double percent = 0;
          int missed = 0;
          if (dayRecords.isNotEmpty) {
            int taken = dayRecords.where((a) => a.status == 'taken').length;
            missed = dayRecords.where((a) => a.status == 'missed').length;
            percent = (taken / dayRecords.length) * 100;
          }

          dailyAdherence.add(percent);
          barGroups.add(BarChartGroupData(
            x: 6 - i,
            barRods: [BarChartRodData(toY: missed.toDouble(), color: Colors.red.shade400, width: 16, borderRadius: BorderRadius.circular(4))],
          ));
        }

        return Column(
          children: [
            // Adherence Line Chart
            Container(
              height: 250,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Adherence Trend (Last 7 Days)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal)),
                  const SizedBox(height: 24),
                  Expanded(
                    child: LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        minX: 0, maxX: 6, minY: 0, maxY: 100,
                        lineBarsData: [
                          LineChartBarData(
                            spots: List.generate(7, (i) => FlSpot(i.toDouble(), dailyAdherence[i])),
                            isCurved: true,
                            color: Colors.teal,
                            barWidth: 4,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: true),
                            belowBarData: BarAreaData(show: true, color: Colors.teal.withOpacity(0.2)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fade().slideY(begin: 0.1),

            const SizedBox(height: 24),

            // Missed Doses Bar Chart
            Container(
              height: 200,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Missed Doses (Last 7 Days)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red)),
                  const SizedBox(height: 24),
                  Expanded(
                    child: BarChart(
                      BarChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        barGroups: barGroups,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fade().slideY(begin: 0.1),
          ],
        );
      },
    );
  }
}
