import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/connection.dart';

class ConnectionRepository {
  ConnectionRepository(this._firestore, this._functions);

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  Stream<List<ConnectionRequest>> watchIncomingRequests(String userId) {
    return _firestore
        .collection('linkRequests')
        .where('recipientId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map(_requestsFromSnapshot);
  }

  Stream<List<ConnectionRequest>> watchOutgoingRequests(String userId) {
    return _firestore
        .collection('linkRequests')
        .where('senderId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map(_requestsFromSnapshot);
  }

  Stream<List<AccountLink>> watchParentLinks(String parentId) {
    return _firestore
        .collection('accountLinks')
        .where('parentId', isEqualTo: parentId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(AccountLink.fromDocument)
              .toList(growable: false),
        );
  }

  Stream<AccountLink?> watchChildLink(String childId) {
    return _firestore
        .collection('accountLinks')
        .doc(childId)
        .snapshots()
        .map(
          (document) =>
              document.exists ? AccountLink.fromDocument(document) : null,
        );
  }

  Future<LinkedAccountOverview> loadOverview(String childId) async {
    final profile = _firestore.collection('userProfiles').doc(childId);
    final results = await Future.wait([
      profile.collection('stories').get(),
      profile.collection('readingProgress').get(),
      profile.collection('practiceProgress').get(),
      profile.collection('growthActivity').get(),
      profile.collection('reflections').get(),
      _firestore
          .collection('stories')
          .where('published', isEqualTo: true)
          .get(),
    ]);
    return LinkedAccountOverview(
      personalizedStories: _documents(results[0]),
      readingProgress: _documents(results[1]),
      practiceProgress: _documents(results[2]),
      growthActivities: _documents(results[3]),
      reflections: _documents(results[4]),
      sharedStories: _documents(results[5]),
    );
  }

  Future<void> sendRequest(String email) async {
    await _functions.httpsCallable('sendLinkRequest').call({
      'email': email.trim(),
    });
  }

  Future<void> respond({
    required String requestId,
    required String action,
  }) async {
    await _functions.httpsCallable('respondToLinkRequest').call({
      'requestId': requestId,
      'action': action,
    });
  }

  Future<void> unlink({String? childId}) async {
    await _functions.httpsCallable('unlinkAccount').call({'childId': childId});
  }

  static List<ConnectionRequest> _requestsFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final requests = snapshot.docs.map(ConnectionRequest.fromDocument).toList();
    requests.sort((a, b) {
      final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return requests;
  }

  static List<Map<String, dynamic>> _documents(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final documents = snapshot.docs
        .map((document) => {'id': document.id, ...document.data()})
        .toList();
    documents.sort((first, second) {
      DateTime? timestamp(Map<String, dynamic> value) {
        for (final key in ['updatedAt', 'occurredAt', 'createdAt']) {
          final raw = value[key];
          if (raw is Timestamp) return raw.toDate();
          if (raw is DateTime) return raw;
        }
        return null;
      }

      final firstDate =
          timestamp(first) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final secondDate =
          timestamp(second) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return secondDate.compareTo(firstDate);
    });
    return documents;
  }
}
