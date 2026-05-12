import 'package:cloud_firestore/cloud_firestore.dart';

class Medicine {
  final String id;
  final String elderId;
  final String name;
  final String dosage;
  final String frequency; // 'Once', 'Twice', 'Thrice'
  final int stock;
  final List<String> times; // e.g., ["08:00", "20:00"]
  final DateTime startDate;
  final int durationDays; // 0 means continuous

  Medicine({
    required this.id,
    required this.elderId,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.stock,
    required this.times,
    required this.startDate,
    required this.durationDays,
  });

  factory Medicine.fromMap(Map<String, dynamic> data, String documentId) {
    return Medicine(
      id: documentId,
      elderId: data['elderId'] ?? '',
      name: data['name'] ?? '',
      dosage: data['dosage'] ?? '',
      frequency: data['frequency'] ?? 'Once',
      stock: data['stock'] ?? 0,
      times: List<String>.from(data['times'] ?? []),
      startDate: data['startDate'] != null ? (data['startDate'] as Timestamp).toDate() : DateTime.now(),
      durationDays: data['durationDays'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'elderId': elderId,
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'stock': stock,
      'times': times,
      'startDate': Timestamp.fromDate(startDate),
      'durationDays': durationDays,
    };
  }
}
