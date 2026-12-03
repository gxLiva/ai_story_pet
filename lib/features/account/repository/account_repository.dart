import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/account.dart';

class AccountRepository {
  AccountRepository(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _account(String userId) =>
      _firestore.collection('accounts').doc(userId);

  Future<void> createAccount({
    required String userId,
    required String name,
    required String email,
    required bool isParent,
  }) {
    return _account(
      userId,
    ).set(_accountData(name: name, email: email, isParent: isParent));
  }

  Future<void> createReaderAccountAndProfile({
    required String userId,
    required String name,
    required String email,
  }) {
    final batch = _firestore.batch();
    batch.set(
      _account(userId),
      _accountData(name: name, email: email, isParent: false),
    );
    batch.set(_firestore.collection('userProfiles').doc(userId), {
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
    return batch.commit();
  }

  /// Backfills the account/profile records required by the role-aware app for
  /// readers who registered before those records were introduced.
  ///
  /// Existing role data is preserved. A verified Firebase email is synced to
  /// an existing account so email-based connection requests keep working.
  Future<void> ensureReaderAccountAndProfile({
    required String userId,
    required String name,
    required String email,
  }) {
    final account = _account(userId);
    final profile = _firestore.collection('userProfiles').doc(userId);

    return _firestore.runTransaction((transaction) async {
      final accountSnapshot = await transaction.get(account);
      final profileSnapshot = await transaction.get(profile);
      final existingAccount = accountSnapshot.data();
      final isExistingParent = existingAccount?['isParent'] == true;

      if (!accountSnapshot.exists) {
        transaction.set(
          account,
          _accountData(name: name, email: email, isParent: false),
        );
      } else if ((existingAccount?['email'] as String?)?.trim() !=
          email.trim()) {
        // Firebase email changes complete only after the user follows the
        // verification link. Synchronize the verified address on next login
        // so connection requests can find the account by its current email.
        transaction.update(account, {
          'email': email.trim(),
          'emailLower': email.trim().toLowerCase(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      if (!profileSnapshot.exists && !isExistingParent) {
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
      }
    });
  }

  Map<String, Object> _accountData({
    required String name,
    required String email,
    required bool isParent,
  }) {
    return {
      'name': name.trim(),
      'email': email.trim(),
      'emailLower': email.trim().toLowerCase(),
      'isParent': isParent,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Stream<Account?> watchAccount(String userId) {
    return _account(userId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      return Account(
        name: (data['name'] as String?)?.trim() ?? '',
        email: (data['email'] as String?)?.trim() ?? '',
        isParent: data['isParent'] == true,
      );
    });
  }
}
