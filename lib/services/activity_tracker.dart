import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityTracker {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> updateActivity(String uid) async {
    try {
      await _db.collection('users').doc(uid).update({
        'lastActive': Timestamp.now(),
      });
    } catch (e) {
      print("Error updating activity: $e");
    }
  }

  Stream<DateTime?> getLastActive(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (doc.exists && doc.data()!.containsKey('lastActive')) {
        return (doc.data()!['lastActive'] as Timestamp).toDate();
      }
      return null;
    });
  }
}
