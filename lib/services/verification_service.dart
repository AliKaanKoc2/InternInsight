import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/models/verification_request.dart';
import 'write_result.dart';

class VerificationService {
  final CollectionReference<Map<String, dynamic>> _collection =
  FirebaseFirestore.instance.collection('verificationRequests');

  Stream<String?> watchUserId() {
    return FirebaseAuth.instance.authStateChanges().map((user) => user?.uid);
  }

  List<VerificationRequest> _toList(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return snapshot.docs
        .map((doc) => VerificationRequest.fromMap(doc.id, doc.data()))
        .toList();
  }

  // Student: only their own requests (rules require this filter).
  Stream<List<VerificationRequest>> watchMyRequests(String userId) {
    return _collection
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map(_toList);
  }

  // Admin: every request, oldest first.
  Stream<List<VerificationRequest>> watchAllRequests() {
    return _collection.orderBy('submittedAt').snapshots().map(_toList);
  }

  Future<WriteResult> submitRequest(VerificationRequest request) async {
    final data = request.toMap();
    data['userId'] = FirebaseAuth.instance.currentUser!.uid;
    data['status'] = 'Pending';
    data['submittedAt'] = FieldValue.serverTimestamp();
    return waitForServer(_collection.add(data));
  }

  // Admin only: approve or reject.
  Future<WriteResult> updateStatus(
    String id,
    String status, {
    String? rejectReason,
  }) {
    return waitForServer(
      _collection.doc(id).update({
        'status': status,
        'rejectReason': rejectReason,
      }),
    );
  }
}