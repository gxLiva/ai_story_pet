import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../growth/repository/growth_repository.dart';

abstract interface class PracticeProgressDataSource {
  Future<void> saveChoice({
    required String userId,
    required String storyId,
    required String actionId,
  });
}

class FirestorePracticeProgressDataSource
    implements PracticeProgressDataSource {
  FirestorePracticeProgressDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<void> saveChoice({
    required String userId,
    required String storyId,
    required String actionId,
  }) async {
    final now = DateTime.now();
    final progress = _firestore
        .collection('userProfiles')
        .doc(userId)
        .collection('practiceProgress')
        .doc(storyId);
    final activity = _firestore
        .collection('userProfiles')
        .doc(userId)
        .collection('growthActivity')
        .doc('${growthDateKey(now)}_practice_$storyId');
    await progress.set({
      'storyId': storyId,
      'selectedActionId': actionId,
      'completed': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Activity history was added after practice progress. Keep completing a
    // practice successful when an older deployed ruleset has not enabled the
    // new collection yet.
    try {
      await activity.set({
        'type': 'practice',
        'storyId': storyId,
        'localDateKey': growthLocalDateKey(now),
        'occurredAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      debugPrint('[GrowthActivity] Could not log practice activity: $error');
    }
  }
}

class PracticeRepository {
  PracticeRepository(this._dataSource);

  final PracticeProgressDataSource _dataSource;

  Future<void> saveChoice({
    required String userId,
    required String storyId,
    required String actionId,
  }) {
    return _dataSource.saveChoice(
      userId: userId,
      storyId: storyId,
      actionId: actionId,
    );
  }
}
