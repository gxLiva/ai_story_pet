import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../../profile/providers/user_profile_providers.dart';
import '../models/account.dart';
import '../repository/account_repository.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepository(ref.watch(firestoreProvider));
});

final accountProvider = StreamProvider<Account?>((ref) {
  final userId = ref.watch(currentUserProvider)?.uid;
  if (userId == null) return Stream.value(null);
  return ref.watch(accountRepositoryProvider).watchAccount(userId);
});

final activeProfileIdProvider = Provider<String?>((ref) {
  final userId = ref.watch(currentUserProvider)?.uid;
  if (userId == null) return null;
  final account = ref.watch(accountProvider).asData?.value;
  if (account == null) return null;
  return account.isParent ? null : userId;
});

final activeProfileOnboardingProvider = StreamProvider<bool?>((ref) {
  final profileId = ref.watch(activeProfileIdProvider);
  if (profileId == null) return Stream.value(null);
  return ref
      .watch(userProfileRepositoryProvider)
      .watchOnboardingCompleted(profileId)
      .map<bool?>((value) => value);
});
