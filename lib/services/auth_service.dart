import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  AuthService() {
    // Listen to auth state changes
    _auth.authStateChanges().listen((User? user) async {
      if (user != null) {
        await _fetchUserData(user.uid);
      } else {
        _currentUser = null;
      }
      notifyListeners();
    });
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  String _generateLinkingCode() {
    var rng = Random();
    String code = '';
    for (var i = 0; i < 6; i++) {
      code += rng.nextInt(10).toString();
    }
    return code;
  }

  Future<void> _fetchUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _currentUser = AppUser.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
    } catch (e) {
      print("Error fetching user data: $e");
    }
  }

  Future<String?> registerWithEmailAndPassword(String email, String password, String name, String role) async {
    _setLoading(true);
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      User? user = result.user;

      if (user != null) {
        String linkingCode = _generateLinkingCode();
        // Ensure linking code is unique (simplified approach, ideally we should check uniqueness in DB)
        
        AppUser newUser = AppUser(
          id: user.uid,
          email: email,
          name: name,
          role: role,
          linkingCode: linkingCode,
        );

        await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
        _currentUser = newUser;
        _setLoading(false);
        return null; // Success
      }
    } on FirebaseAuthException catch (e) {
      _setLoading(false);
      return e.message;
    } catch (e) {
      _setLoading(false);
      return e.toString();
    }
    _setLoading(false);
    return "Unknown error occurred";
  }

  Future<String?> signInWithEmailAndPassword(String email, String password) async {
    _setLoading(true);
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      // User data will be fetched in the auth state listener
      _setLoading(false);
      return null; // Success
    } on FirebaseAuthException catch (e) {
      _setLoading(false);
      return e.message;
    } catch (e) {
      _setLoading(false);
      return e.toString();
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Caregiver links to Elder using elder's code
  Future<String?> linkWithElder(String elderCode) async {
    if (_currentUser == null || _currentUser!.role != 'caregiver') {
      return "Only caregivers can link to elders using a code.";
    }

    _setLoading(true);
    try {
      // Find the elder with this code
      QuerySnapshot query = await _firestore.collection('users')
          .where('role', isEqualTo: 'elder')
          .where('linkingCode', isEqualTo: elderCode)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        _setLoading(false);
        return "Invalid linking code.";
      }

      String elderId = query.docs.first.id;

      // Update caregiver document
      await _firestore.collection('users').doc(_currentUser!.id).update({
        'linkedUserId': elderId,
      });

      // Optionally update elder's document to point back (for two-way mapping)
      await _firestore.collection('users').doc(elderId).update({
        'linkedUserId': _currentUser!.id,
      });

      // Update local state
      _currentUser = AppUser(
        id: _currentUser!.id,
        email: _currentUser!.email,
        name: _currentUser!.name,
        role: _currentUser!.role,
        linkingCode: _currentUser!.linkingCode,
        linkedUserId: elderId,
      );

      _setLoading(false);
      notifyListeners();
      return null; // Success
    } catch (e) {
      _setLoading(false);
      return e.toString();
    }
  }
}
