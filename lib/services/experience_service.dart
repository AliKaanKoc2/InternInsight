import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/models/experience.dart';
import 'write_result.dart';

/// The current list and whether it comes from the copy on this device
/// (true) or was confirmed by the server (false).
typedef ExperienceFeed = ({List<Experience> experiences, bool fromCache});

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
  // Firestore keeps the last loaded list on the device. Metadata changes tell
  // us when we switch between that copy and live data.
  Stream<ExperienceFeed> watchExperiences() {
    return _collection
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => (
            experiences: snapshot.docs
                .map(
                  (doc) => Experience.fromMap(
                    doc.id,
                    doc.data(),
                    isPending: doc.metadata.hasPendingWrites,
                  ),
                )
                .toList(),
            fromCache: snapshot.metadata.isFromCache,
          ),
        );
  }

  // CREATE
  Future<WriteResult> addExperience(Experience experience) async {
    final data = experience.toMap();

    data['authorId'] = _currentUserId;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['isVerified'] = false;

    return waitForServer(_collection.add(data));
  }

  // UPDATE
  Future<WriteResult> updateExperience(Experience experience) async {
    final userId = _currentUserId;

    if (experience.authorId != userId) {
      throw StateError('You can only edit your own experiences.');
    }

    final data = experience.toMap();

    data.remove('authorId');
    data.remove('createdAt');
    data.remove('isVerified');

    return waitForServer(_collection.doc(experience.id).update(data));
  }

  // DELETE
  Future<WriteResult> deleteExperience(Experience experience) async {
    final userId = _currentUserId;

    if (experience.authorId != userId) {
      throw StateError('You can only delete your own experiences.');
    }

    return waitForServer(_collection.doc(experience.id).delete());
  }
}
