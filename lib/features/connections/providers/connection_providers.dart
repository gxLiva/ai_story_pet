import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../../profile/providers/user_profile_providers.dart';
import '../models/connection.dart';
import '../repository/connection_repository.dart';

final connectionFunctionsProvider = Provider<FirebaseFunctions>((ref) {
  return FirebaseFunctions.instance;
});

final connectionRepositoryProvider = Provider<ConnectionRepository>((ref) {
  return ConnectionRepository(
    ref.watch(firestoreProvider),
    ref.watch(connectionFunctionsProvider),
  );
});

final incomingConnectionRequestsProvider =
    StreamProvider<List<ConnectionRequest>>((ref) {
      final userId = ref.watch(currentUserProvider)?.uid;
      if (userId == null) return Stream.value(const []);
      return ref
          .watch(connectionRepositoryProvider)
          .watchIncomingRequests(userId);
    });

final outgoingConnectionRequestsProvider =
    StreamProvider<List<ConnectionRequest>>((ref) {
      final userId = ref.watch(currentUserProvider)?.uid;
      if (userId == null) return Stream.value(const []);
      return ref
          .watch(connectionRepositoryProvider)
          .watchOutgoingRequests(userId);
    });

final parentLinksProvider = StreamProvider<List<AccountLink>>((ref) {
  final userId = ref.watch(currentUserProvider)?.uid;
  if (userId == null) return Stream.value(const []);
  return ref.watch(connectionRepositoryProvider).watchParentLinks(userId);
});

final childLinkProvider = StreamProvider<AccountLink?>((ref) {
  final userId = ref.watch(currentUserProvider)?.uid;
  if (userId == null) return Stream.value(null);
  return ref.watch(connectionRepositoryProvider).watchChildLink(userId);
});

final linkedAccountOverviewProvider =
    FutureProvider.family<LinkedAccountOverview, String>((ref, childId) {
      return ref.watch(connectionRepositoryProvider).loadOverview(childId);
    });
