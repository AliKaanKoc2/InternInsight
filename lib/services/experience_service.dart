import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/models/experience.dart';

class ExperienceService {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('experiences');

  String get _currentUserId {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('You must be logged in.');
    }

    return user.uid;
  }

  Stream<String?> watchUserId() {
    return FirebaseAuth.instance.authStateChanges().map((user) => user?.uid);
  }

  // READ
  Stream<List<Experience>> watchExperiences() {
    return _collection.orderBy('createdAt', descending: true).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        return Experience.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  // CREATE
  Future<String> addExperience(Experience experience) async {
    final data = experience.toMap();

    data['authorId'] = _currentUserId;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['isVerified'] = false;

    final doc = await _collection.add(data);

    return doc.id;
  }

  // UPDATE
  Future<void> updateExperience(Experience experience) async {
    final userId = _currentUserId;

    if (experience.authorId != userId) {
      throw StateError('You can only edit your own experiences.');
    }

    final data = experience.toMap();

    data.remove('authorId');
    data.remove('createdAt');
    data.remove('isVerified');

    await _collection.doc(experience.id).update(data);
  }

  // DELETE
  Future<void> deleteExperience(Experience experience) async {
    final userId = _currentUserId;

    if (experience.authorId != userId) {
      throw StateError('You can only delete your own experiences.');
    }

    await _collection.doc(experience.id).delete();
  }
}
