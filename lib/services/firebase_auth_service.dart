import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/models/student_profile.dart';
import 'auth_service.dart';
import 'write_result.dart';

class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final CollectionReference<Map<String, dynamic>> _users = FirebaseFirestore
      .instance
      .collection('users');

  // Emits the logged-in user's id, or null after logout.
  @override
  Stream<String?> watchSession() {
    return _auth.authStateChanges().map((user) => user?.uid);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RegistrationResult> register({
    required String email,
    required String password,
    required String fullName,
    required String major,
    required int graduationYear,
  }) async {
    // 1. Create the account in Firebase Authentication.
    final UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw _mapError(error);
    }

    // 2. Save the profile to Firestore under users/{uid}.
    final profile = StudentProfile(
      uid: credential.user!.uid,
      email: email,
      fullName: fullName,
      major: major,
      graduationYear: graduationYear,
    );
    try {
      await saveProfile(profile);
      return (profile: profile, saved: true);
    } catch (_) {
      // Account exists but the profile could not be saved yet.
      return (profile: profile, saved: false);
    }
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<StudentProfile?> loadProfile(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return null;
    return StudentProfile.fromMap(doc.id, doc.data());
  }

  @override
  Future<void> saveProfile(StudentProfile profile) async {
    if (_auth.currentUser?.uid != profile.uid) {
      throw StateError('You can only save your own profile.');
    }
    // Offline, Firestore keeps the change and sends it later.
    await waitForServer(_users.doc(profile.uid).set(profile.toMap()));
  }

  @override
  Future<void> signOut() => _auth.signOut();

  // Turns Firebase error codes into the errors AuthProvider understands.
  Object _mapError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return AuthFailure.invalidCredentials;
      case 'email-already-in-use':
        return AuthFailure.emailInUse;
      case 'weak-password':
        return AuthFailure.weakPassword;
      case 'network-request-failed':
        return AuthFailure.network;
      case 'too-many-requests':
        return AuthFailure.tooManyAttempts;
      default:
        return error;
    }
  }
}
