import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/growth_data.dart';

class GrowthRepository {
  GrowthRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _userCollection(
    String userId,
    String collection,
  ) {
    return _firestore
        .collection('userProfiles')
        .doc(userId)
        .collection(collection);
  }

  Stream<List<GrowthCompletion>> watchStoryCompletions(String userId) {
    return _watchCompletions(userId, 'readingProgress');
  }

  Stream<List<GrowthCompletion>> watchPracticeCompletions(String userId) {
    return _watchCompletions(userId, 'practiceProgress');
  }

  Stream<List<GrowthCompletion>> _watchCompletions(
    String userId,
    String collection,
  ) {
    return _userCollection(userId, collection).snapshots().map(
      (snapshot) => snapshot.docs
          .map((document) {
            final data = document.data();
            return GrowthCompletion(
              storyId: document.id,
              completed: data['completed'] == true,
              updatedAt: _dateTime(data['updatedAt']),
            );
          })
          .toList(growable: false),
    );
  }

  Stream<List<GrowthActivity>> watchActivities(String userId) {
    return _userCollection(userId, 'growthActivity').snapshots().map(
      (snapshot) => snapshot.docs
          .map((document) {
            final data = document.data();
            final type = data['type'] == 'practice'
                ? GrowthActivityType.practice
                : GrowthActivityType.reading;
            return GrowthActivity(
              type: type,
              date: _activityDate(data),
              storyId: data['storyId'] is String
                  ? data['storyId'] as String
                  : document.id,
            );
          })
          .toList(growable: false),
    );
  }

  static DateTime _activityDate(Map<String, dynamic> data) {
    final key = data['localDateKey'];
    if (key is String) {
      final parsed = DateTime.tryParse(key);
      if (parsed != null) return parsed;
    }
    return _dateTime(data['occurredAt']) ?? DateTime.now();
  }

  static DateTime? _dateTime(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

String growthDateKey(DateTime value) {
  return '${value.year.toString().padLeft(4, '0')}'
      '${value.month.toString().padLeft(2, '0')}'
      '${value.day.toString().padLeft(2, '0')}';
}

String growthLocalDateKey(DateTime value) {
  return '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
