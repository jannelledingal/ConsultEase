
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db =
      FirebaseFirestore.instance;

  Stream<User?> get authState => _auth.userChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanName.length < 2) {
      throw Exception('Enter your full name.');
    }

    if (role != 'student' && role != 'faculty') {
      throw Exception('Invalid registration role.');
    }

    if (password.length < 8) {
      throw Exception('Use at least 8 characters.');
    }

    User? newUser;
    bool profileSaved = false;

    try {
      final result =
          await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      newUser = result.user;

      if (newUser == null) {
        throw Exception('Account creation failed.');
      }

      await _db.collection('users').doc(newUser.uid).set({
        'name': cleanName,
        'email': cleanEmail,
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
      });

      profileSaved = true;

      await newUser.sendEmailVerification();
      await _auth.signOut();
    } catch (error) {
      // Clean up a newly created account if its
      // Firestore profile was rejected.
      if (newUser != null && !profileSaved) {
        try {
          await newUser.delete();
        } catch (_) {
          // A failed cleanup may need administrator review.
        }
      }

      await _auth.signOut();
      rethrow;
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  Future<bool> checkEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    await user.reload();
    await _auth.currentUser?.getIdToken(true);

    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> resendVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user is signed in.');
    }

    await user.sendEmailVerification();
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim().toLowerCase(),
    );
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}
