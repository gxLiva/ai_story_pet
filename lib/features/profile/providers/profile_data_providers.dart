import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../account/providers/account_providers.dart';
import '../models/user_profile.dart';
import 'user_profile_providers.dart';

final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final profileId = ref.watch(activeProfileIdProvider);
  if (profileId == null) return Stream.value(null);
  return ref.watch(userProfileRepositoryProvider).watchProfile(profileId);
});

final linkedUserProfileProvider = StreamProvider.family<UserProfile?, String>((
  ref,
  profileId,
) {
  return ref.watch(userProfileRepositoryProvider).watchProfile(profileId);
});
