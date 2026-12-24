import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/models/organization.dart';

class OrganizationService {
  final CollectionReference<Map<String, dynamic>> _collection =
  FirebaseFirestore.instance.collection('organizations');

  // Logged-in user's id (null after logout).
  Stream<String?> watchUserId() {
    return FirebaseAuth.instance.authStateChanges().map((user) => user?.uid);
  }

  // READ: live list of organizations, sorted by name.
  Stream<List<Organization>> watchOrganizations() {
    return _collection.orderBy('name').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Organization.fromMap(doc.id, doc.data()))
          .toList();
    });
  }
}
