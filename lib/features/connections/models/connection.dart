import 'package:cloud_firestore/cloud_firestore.dart';

class ConnectionRequest {
  const ConnectionRequest({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.senderName,
    required this.recipientName,
    required this.senderIsParent,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String recipientId;
  final String senderName;
  final String recipientName;
  final bool senderIsParent;
  final DateTime? createdAt;

  factory ConnectionRequest.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    final createdAt = data['createdAt'];
    return ConnectionRequest(
      id: document.id,
      senderId: data['senderId'] as String? ?? '',
      recipientId: data['recipientId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? 'Account',
      recipientName: data['recipientName'] as String? ?? 'Account',
      senderIsParent: data['senderIsParent'] == true,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }
}

class AccountLink {
  const AccountLink({
    required this.childId,
    required this.parentId,
    required this.childName,
    required this.parentName,
  });

  final String childId;
  final String parentId;
  final String childName;
  final String parentName;

  factory AccountLink.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    return AccountLink(
      childId: data['childId'] as String? ?? document.id,
      parentId: data['parentId'] as String? ?? '',
      childName: data['childName'] as String? ?? 'Reader',
      parentName: data['parentName'] as String? ?? 'Parent',
    );
  }
}

class LinkedAccountOverview {
  const LinkedAccountOverview({
    required this.personalizedStories,
    required this.sharedStories,
    required this.readingProgress,
    required this.practiceProgress,
    required this.growthActivities,
    required this.reflections,
  });

  final List<Map<String, dynamic>> personalizedStories;
  final List<Map<String, dynamic>> sharedStories;
  final List<Map<String, dynamic>> readingProgress;
  final List<Map<String, dynamic>> practiceProgress;
  final List<Map<String, dynamic>> growthActivities;
  final List<Map<String, dynamic>> reflections;
}
