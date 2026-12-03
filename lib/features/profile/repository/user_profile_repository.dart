import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';

class UserProfileRepository {
  UserProfileRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _profile(String userId) {
    return _firestore.collection('userProfiles').doc(userId);
  }

  Future<void> createProfileIfMissing({
    required String userId,
    required String name,
    required String email,
  }) {
    final profile = _profile(userId);
    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(profile);
      if (snapshot.exists) return;

      transaction.set(profile, {
        'ownerId': userId,
        'profileType': 'self',
        'name': name.trim(),
        'email': email.trim(),
        'age': null,
        'birthday': null,
        'avatarKey': 'initials',
        'gender': null,
        'readingGoals': <String>[],
        'hobbies': <String>[],
        'onboardingCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<bool> watchOnboardingCompleted(String userId) {
    return _profile(userId).snapshots().map(
      (snapshot) => snapshot.data()?['onboardingCompleted'] == true,
    );
  }

  Stream<UserProfile?> watchProfile(String userId) {
    return _profile(userId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      final birthday = data['birthday'];
      return UserProfile(
        name:
            data['name'] is String && (data['name'] as String).trim().isNotEmpty
            ? (data['name'] as String).trim()
            : 'Reader',
        age: data['age'] is int ? data['age'] as int : null,
        birthday: birthday is Timestamp
            ? birthday.toDate()
            : birthday is DateTime
            ? birthday
            : null,
        gender: data['gender'] is String ? data['gender'] as String : null,
        avatarKey: data['avatarKey'] is String
            ? data['avatarKey'] as String
            : 'initials',
        hobbies: _stringList(data['hobbies']),
        readingGoals: _stringList(data['readingGoals']),
      );
    });
  }

  Future<void> completeOnboarding({
    required String userId,
    required int age,
    required String gender,
    required List<String> readingGoals,
    required List<String> hobbies,
  }) {
    return _profile(userId).update({
      'ownerId': userId,
      'profileType': 'self',
      'age': age,
      'gender': gender,
      'readingGoals': readingGoals,
      'hobbies': hobbies,
      'onboardingCompleted': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateInterests({
    required String userId,
    required List<String> readingGoals,
    required List<String> hobbies,
  }) {
    return _profile(userId).set({
      'readingGoals': readingGoals,
      'hobbies': hobbies,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateSettings({
    required String userId,
    required String name,
    required DateTime birthday,
    required String avatarKey,
  }) {
    return _profile(userId).set({
      'name': name.trim(),
      'birthday': Timestamp.fromDate(birthday),
      'age': _ageOn(birthday, DateTime.now()),
      'avatarKey': avatarKey,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateLinkedProfile({
    required String profileId,
    required String name,
    required DateTime birthday,
    required String gender,
    required List<String> readingGoals,
    required List<String> hobbies,
  }) {
    return _profile(profileId).update({
      'name': name.trim(),
      'birthday': Timestamp.fromDate(birthday),
      'age': _ageOn(birthday, DateTime.now()),
      'gender': gender,
      'readingGoals': readingGoals,
      'hobbies': hobbies,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return value.whereType<String>().toList(growable: false);
  }

  static int _ageOn(DateTime birthday, DateTime today) {
    var age = today.year - birthday.year;
    if (today.month < birthday.month ||
        (today.month == birthday.month && today.day < birthday.day)) {
      age -= 1;
    }
    return age;
  }
}
