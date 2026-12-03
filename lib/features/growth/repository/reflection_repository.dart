import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reflection_note.dart';

abstract interface class ReflectionDataSource {
  Stream<List<Map<String, dynamic>>> watchReflections(String userId);

  Future<void> createReflection({
    required String userId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  });

  Future<void> updateReflection({
    required String userId,
    required String reflectionId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  });

  Future<void> deleteReflection({
    required String userId,
    required String reflectionId,
  });
}

class FirestoreReflectionDataSource implements ReflectionDataSource {
  FirestoreReflectionDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _reflections(String userId) {
    return _firestore
        .collection('userProfiles')
        .doc(userId)
        .collection('reflections');
  }

  @override
  Stream<List<Map<String, dynamic>>> watchReflections(String userId) {
    return _reflections(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => {...document.data(), 'id': document.id})
              .toList(growable: false),
        );
  }

  @override
  Future<void> createReflection({
    required String userId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) {
    return _reflections(userId).add({
      'title': title,
      'sourceType': sourceType.name,
      'sourceLabel': sourceLabel,
      'text': text,
      'colorValue': colorValue,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateReflection({
    required String userId,
    required String reflectionId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) {
    return _reflections(userId).doc(reflectionId).update({
      'title': title,
      'sourceType': sourceType.name,
      'sourceLabel': sourceLabel,
      'text': text,
      'colorValue': colorValue,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteReflection({
    required String userId,
    required String reflectionId,
  }) {
    return _reflections(userId).doc(reflectionId).delete();
  }
}

class ReflectionRepository {
  ReflectionRepository(this._dataSource);

  final ReflectionDataSource _dataSource;

  Stream<List<ReflectionNote>> watchReflections(String userId) {
    return _dataSource
        .watchReflections(userId)
        .map((documents) => documents.map(_fromMap).toList(growable: false));
  }

  Future<void> createReflection({
    required String userId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) {
    return _dataSource.createReflection(
      userId: userId,
      title: title.trim(),
      sourceType: sourceType,
      sourceLabel: sourceLabel.trim(),
      text: text.trim(),
      colorValue: colorValue,
    );
  }

  Future<void> updateReflection({
    required String userId,
    required String reflectionId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) {
    return _dataSource.updateReflection(
      userId: userId,
      reflectionId: reflectionId,
      title: title.trim(),
      sourceType: sourceType,
      sourceLabel: sourceLabel.trim(),
      text: text.trim(),
      colorValue: colorValue,
    );
  }

  Future<void> deleteReflection({
    required String userId,
    required String reflectionId,
  }) {
    return _dataSource.deleteReflection(
      userId: userId,
      reflectionId: reflectionId,
    );
  }

  static ReflectionNote _fromMap(Map<String, dynamic> map) {
    final createdAt = map['createdAt'];
    return ReflectionNote(
      id: map['id'] as String,
      title:
          map['title'] is String && (map['title'] as String).trim().isNotEmpty
          ? (map['title'] as String).trim()
          : map['sourceLabel'] is String
          ? map['sourceLabel'] as String
          : 'Reflection',
      sourceType: map['sourceType'] == 'topic'
          ? ReflectionSourceType.topic
          : ReflectionSourceType.story,
      sourceLabel: map['sourceLabel'] is String
          ? map['sourceLabel'] as String
          : 'Reflection',
      text: map['text'] is String ? map['text'] as String : '',
      colorValue: map['colorValue'] is int
          ? map['colorValue'] as int
          : 0xFFFFD978,
      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : createdAt is DateTime
          ? createdAt
          : DateTime.now(),
    );
  }
}
