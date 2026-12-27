import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'write_result.dart';

class UserCollectionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<String?> watchUserId() {
    return _auth.authStateChanges().map((user) => user?.uid);
  }

  CollectionReference<Map<String, dynamic>> _collection(
    String userId,
    String collectionName,
  ) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection(collectionName);
  }

  Stream<List<String>> watchIds(
    String userId,
    String collectionName,
    String timestampField,
  ) {
    return _collection(
      userId,
      collectionName,
    ).orderBy(timestampField, descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.id).toList();
    });
  }

  Future<WriteResult> addItem(
    String userId,
    String collectionName,
    String itemId,
    String timestampField,
  ) async {
    if (_auth.currentUser?.uid != userId) {
      throw StateError('Invalid user session.');
    }

    return waitForServer(
      _collection(
        userId,
        collectionName,
      ).doc(itemId).set({timestampField: FieldValue.serverTimestamp()}),
    );
  }

  Future<WriteResult> removeItem(
    String userId,
    String collectionName,
    String itemId,
  ) async {
    if (_auth.currentUser?.uid != userId) {
      throw StateError('Invalid user session.');
    }

    return waitForServer(
      _collection(userId, collectionName).doc(itemId).delete(),
    );
  }
}
