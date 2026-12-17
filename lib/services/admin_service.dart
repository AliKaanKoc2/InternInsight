import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<String?> watchUserId() {
    return _auth.authStateChanges().map((user) => user?.uid);
  }

  Stream<bool> watchAdminStatus(String uid) {
    return _firestore
        .collection('admins')
        .doc(uid)
        .snapshots()
        .map((document) => document.exists);
  }
}
