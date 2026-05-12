import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/adherence_model.dart';

class AdherenceHistoryScreen extends StatefulWidget {
  final String elderId;
  const AdherenceHistoryScreen({super.key, required this.elderId});

  @override
  State<AdherenceHistoryScreen> createState() => _AdherenceHistoryScreenState();
}

class _AdherenceHistoryScreenState extends State<AdherenceHistoryScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final fs = Provider.of<FirestoreService>(context, listen: false);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Adherence Calendar', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Heatmap Calendar
          StreamBuilder<List<Adherence>>(
            stream: fs.getMonthlyAdherence(widget.elderId, _focusedDay),
            builder: (context, snapshot) {
              final adherences = snapshot.data ?? [];
              
              // Group adherences by date
              Map<DateTime, List<Adherence>> groupedAdherences = {};
              for (var a in adherences) {
                DateTime dateOnly = DateTime(a.date.year, a.date.month, a.date.day);
                if (groupedAdherences[dateOnly] == null) {
                  groupedAdherences[dateOnly] = [];
                }
                groupedAdherences[dateOnly]!.add(a);
              }

              return Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))
                  ]
                ),
                child: TableCalendar(
                  firstDay: DateTime.utc(2023, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                  },
                  onPageChanged: (focusedDay) {
                    setState(() => _focusedDay = focusedDay);
                  },
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  calendarBuilders: CalendarBuilders(
                    defaultBuilder: (context, day, focusedDay) {
                      return _buildHeatmapCell(day, groupedAdherences);
                    },
                    todayBuilder: (context, day, focusedDay) {
                      return _buildHeatmapCell(day, groupedAdherences, isToday: true);
                    },
                    selectedBuilder: (context, day, focusedDay) {
                      return _buildHeatmapCell(day, groupedAdherences, isSelected: true);
                    },
                  ),
                ),
              );
            },
          ),
          
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Daily Records', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
            ),
          ),
          const SizedBox(height: 8),
          
          // Daily Records List
          Expanded(
            child: StreamBuilder<List<Adherence>>(
              stream: fs.getAdherenceForDate(widget.elderId, _selectedDay),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                   return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                   return Center(
                     child: Column(
                       mainAxisAlignment: MainAxisAlignment.center,
                       children: [
                         Icon(Icons.event_busy, size: 64, color: Colors.grey.shade300),
                         const SizedBox(height: 16),
                         const Text('No medicines scheduled.', style: TextStyle(fontSize: 18, color: Colors.grey)),
                       ],
                     ),
                   );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: snapshot.data!.length,
                  itemBuilder: (context, index) {
                    final adherence = snapshot.data![index];
                    IconData statusIcon = Icons.help;
                    Color statusColor = Colors.grey;

                    if (adherence.status == 'taken') {
                      statusIcon = Icons.check_circle;
                      statusColor = Colors.green;
                    } else if (adherence.status == 'missed') {
                      statusIcon = Icons.cancel;
                      statusColor = Colors.red;
                    } else {
                      statusIcon = Icons.schedule;
                      statusColor = Colors.orange;
                    }

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: statusColor.withOpacity(0.1), shape: BoxShape.circle),
                          child: Icon(statusIcon, color: statusColor, size: 32),
                        ),
                        title: Text(adherence.medicineName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        subtitle: Text('Scheduled: ${adherence.scheduledTime}'),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(20)),
                          child: Text(
                            adherence.status.toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeatmapCell(DateTime day, Map<DateTime, List<Adherence>> data, {bool isSelected = false, bool isToday = false}) {
    DateTime dateOnly = DateTime(day.year, day.month, day.day);
    List<Adherence> dayRecords = data[dateOnly] ?? [];

    Color cellColor = Colors.grey.shade100; // Default (No records)
    Color textColor = Colors.black87;

    if (dayRecords.isNotEmpty) {
      int total = dayRecords.length;
      int taken = dayRecords.where((a) => a.status == 'taken').length;
      int missed = dayRecords.where((a) => a.status == 'missed').length;

      if (missed > 0) {
        cellColor = Colors.red.shade300; // Missed something
        textColor = Colors.white;
      } else if (taken == total) {
        cellColor = Colors.green.shade400; // Perfect day
        textColor = Colors.white;
      } else if (taken > 0) {
        cellColor = Colors.orange.shade300; // Partial / Late
        textColor = Colors.white;
      } else {
        cellColor = Colors.blue.shade100; // All pending (future/today)
      }
    }

    if (isSelected) {
      return Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: cellColor,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.teal, width: 3),
        ),
        alignment: Alignment.center,
        child: Text('${day.day}', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
      );
    }

    return Container(
      margin: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: cellColor,
        shape: BoxShape.circle,
        border: isToday ? Border.all(color: Colors.black, width: 2) : null,
      ),
      alignment: Alignment.center,
      child: Text('${day.day}', style: TextStyle(color: textColor, fontWeight: isToday ? FontWeight.bold : FontWeight.normal)),
    );
  }
}
