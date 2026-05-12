import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/medicine_model.dart';
import '../models/adherence_model.dart';
import '../models/contact_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Medicine CRUD
  Future<void> addMedicine(Medicine medicine) async {
    DocumentReference docRef = await _db.collection('medicines').add(medicine.toMap());
    Medicine savedMedicine = Medicine(
      id: docRef.id,
      elderId: medicine.elderId,
      name: medicine.name,
      dosage: medicine.dosage,
      frequency: medicine.frequency,
      stock: medicine.stock,
      times: medicine.times,
      startDate: medicine.startDate,
      durationDays: medicine.durationDays,
    );

    // Pre-generate schedule
    int daysToGenerate = savedMedicine.durationDays > 0 ? savedMedicine.durationDays : 30; // Pre-generate 30 days for continuous
    if (daysToGenerate > 90) daysToGenerate = 90; // Cap to 90 days for batch limit safety

    WriteBatch batch = _db.batch();
    
    for (int i = 0; i < daysToGenerate; i++) {
      DateTime currentDate = savedMedicine.startDate.add(Duration(days: i));
      DateTime startOfDay = DateTime(currentDate.year, currentDate.month, currentDate.day);

      for (String timeStr in savedMedicine.times) {
        DocumentReference adherenceRef = _db.collection('adherence').doc();
        batch.set(adherenceRef, {
          'elderId': savedMedicine.elderId,
          'medicineId': savedMedicine.id,
          'medicineName': savedMedicine.name,
          'scheduledTime': timeStr,
          'date': Timestamp.fromDate(startOfDay),
          'status': 'pending',
        });
      }
    }
    
    await batch.commit();
  }

  Stream<List<Medicine>> getMedicines(String elderId) {
    return _db.collection('medicines')
        .where('elderId', isEqualTo: elderId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Medicine.fromMap(doc.data(), doc.id)).toList());
  }

  Future<void> deleteMedicine(String medicineId) async {
    // Delete the medicine document
    await _db.collection('medicines').doc(medicineId).delete();

    // Delete all associated adherence records (cascading delete)
    QuerySnapshot adherenceSnapshot = await _db.collection('adherence').where('medicineId', isEqualTo: medicineId).get();
    WriteBatch batch = _db.batch();
    for (var doc in adherenceSnapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // Adherence Logic
  Future<void> _generateAdherenceForDay(String elderId, Medicine medicine, DateTime date) async {
    // Generate records for each time in medicine.times
    DateTime startOfDay = DateTime(date.year, date.month, date.day);
    
    for (String timeStr in medicine.times) {
      Adherence adherence = Adherence(
        id: '', // Firestore will generate
        elderId: elderId,
        medicineId: medicine.id,
        medicineName: medicine.name,
        scheduledTime: timeStr,
        date: startOfDay,
        status: 'pending',
      );
      await _db.collection('adherence').add(adherence.toMap());
    }
  }

  Stream<List<Adherence>> getTodayAdherence(String elderId) {
    return getAdherenceForDate(elderId, DateTime.now());
  }

  Future<void> generateDailyAdherenceIfNeeded(String elderId) async {
    DateTime now = DateTime.now();
    DateTime startOfDay = DateTime(now.year, now.month, now.day);

    // Get all medicines for this elder
    QuerySnapshot medsSnapshot = await _db.collection('medicines').where('elderId', isEqualTo: elderId).get();
    
    for (var doc in medsSnapshot.docs) {
      Medicine med = Medicine.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      
      // Check if current day is within the duration
      int daysElapsed = now.difference(med.startDate).inDays;
      if (med.durationDays > 0 && daysElapsed >= med.durationDays) {
        continue; // The prescription has ended!
      }

      // Check if adherence already exists for today
      QuerySnapshot adherenceSnapshot = await _db.collection('adherence')
          .where('medicineId', isEqualTo: med.id)
          .where('date', isEqualTo: Timestamp.fromDate(startOfDay))
          .get();

      if (adherenceSnapshot.docs.isEmpty) {
        // Generate records for today since they don't exist
        WriteBatch batch = _db.batch();
        for (String timeStr in med.times) {
          DocumentReference adherenceRef = _db.collection('adherence').doc();
          batch.set(adherenceRef, {
            'elderId': elderId,
            'medicineId': med.id,
            'medicineName': med.name,
            'scheduledTime': timeStr,
            'date': Timestamp.fromDate(startOfDay),
            'status': 'pending',
          });
        }
        await batch.commit();
      }
    }
  }

  Stream<List<Adherence>> getAdherenceForDate(String elderId, DateTime date) {
    DateTime startOfDay = DateTime(date.year, date.month, date.day);
    
    return _db.collection('adherence')
        .where('elderId', isEqualTo: elderId)
        .where('date', isEqualTo: Timestamp.fromDate(startOfDay))
        .orderBy('scheduledTime')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Adherence.fromMap(doc.data(), doc.id)).toList());
  }

  Stream<List<Adherence>> getMonthlyAdherence(String elderId, DateTime month) {
    DateTime startOfMonth = DateTime(month.year, month.month, 1);
    DateTime endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    
    return _db.collection('adherence')
        .where('elderId', isEqualTo: elderId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Adherence.fromMap(doc.data(), doc.id)).toList());
  }

  Future<void> markDoseTaken(String adherenceId, String medicineId) async {
    WriteBatch batch = _db.batch();

    // 1. Update adherence status
    DocumentReference adherenceRef = _db.collection('adherence').doc(adherenceId);
    batch.update(adherenceRef, {
      'status': 'taken',
      'takenAt': Timestamp.now(),
    });

    // 2. Decrement stock
    DocumentReference medicineRef = _db.collection('medicines').doc(medicineId);
    batch.update(medicineRef, {
      'stock': FieldValue.increment(-1),
    });

    await batch.commit();
  }

  Future<void> updateMedicineStock(String medicineId, int newStock) async {
    await _db.collection('medicines').doc(medicineId).update({
      'stock': newStock,
    });
  }

  // Scheduled job (or run periodically on app open) to check missed doses
  Future<void> checkMissedDoses(String elderId) async {
    DateTime now = DateTime.now();
    DateTime startOfDay = DateTime(now.year, now.month, now.day);
    String currentTimeStr = DateFormat('HH:mm').format(now);

    QuerySnapshot pendingSnapshot = await _db.collection('adherence')
        .where('elderId', isEqualTo: elderId)
        .where('date', isEqualTo: Timestamp.fromDate(startOfDay))
        .where('status', isEqualTo: 'pending')
        .get();

    WriteBatch batch = _db.batch();

    for (var doc in pendingSnapshot.docs) {
      Adherence adherence = Adherence.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      
      // Compare time strings (e.g., "08:00" < "09:30")
      // Simplistic check: If current time is strictly greater than scheduled time by some margin (let's say we just check if it's strictly >)
      if (currentTimeStr.compareTo(adherence.scheduledTime) > 0) {
        // It's past the time. Mark as missed.
        batch.update(doc.reference, {'status': 'missed'});
      }
    }

    await batch.commit();
  }
}
