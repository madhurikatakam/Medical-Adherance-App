import 'package:cloud_firestore/cloud_firestore.dart';

class Adherence {
  final String id;
  final String elderId;
  final String medicineId;
  final String medicineName;
  final String scheduledTime; // e.g. "08:00"
  final DateTime date; // The specific day this adherence belongs to
  final String status; // 'pending', 'taken', 'missed'
  final DateTime? takenAt;

  Adherence({
    required this.id,
    required this.elderId,
    required this.medicineId,
    required this.medicineName,
    required this.scheduledTime,
    required this.date,
    required this.status,
    this.takenAt,
  });

  factory Adherence.fromMap(Map<String, dynamic> data, String documentId) {
    return Adherence(
      id: documentId,
      elderId: data['elderId'] ?? '',
      medicineId: data['medicineId'] ?? '',
      medicineName: data['medicineName'] ?? '',
      scheduledTime: data['scheduledTime'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      status: data['status'] ?? 'pending',
      takenAt: data['takenAt'] != null ? (data['takenAt'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'elderId': elderId,
      'medicineId': medicineId,
      'medicineName': medicineName,
      'scheduledTime': scheduledTime,
      'date': Timestamp.fromDate(date),
      'status': status,
      'takenAt': takenAt != null ? Timestamp.fromDate(takenAt!) : null,
    };
  }
}
