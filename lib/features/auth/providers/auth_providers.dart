import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../account/models/account.dart';
import '../../account/providers/account_providers.dart';
import '../repository/auth_repository.dart';

/// Provides the Firebase Authentication instance used by the app.
///
/// Keeping this behind a provider allows tests to replace Firebase with a
/// controlled implementation.
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

/// Provides the repository responsible for authentication data operations.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(firebaseAuth: ref.watch(firebaseAuthProvider));
});

/// Emits the signed-in user and updates whenever the session changes.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// Provides the current user when authentication has finished loading.
final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).asData?.value;
});

enum AppSessionStatus {
  loading,
  signedOut,
  parentDashboard,
  needsOnboarding,
  ready,
}

class AppSessionNotifier extends ChangeNotifier {
  AppSessionStatus _status = AppSessionStatus.loading;

  AppSessionStatus get status => _status;

  void update(
    AsyncValue<User?> authState,
    AsyncValue<Account?> accountState,
    String? activeProfileId,
    AsyncValue<bool?> onboardingState,
  ) {
    if (authState.isLoading) {
      _setStatus(AppSessionStatus.loading);
      return;
    }

    final user = authState.asData?.value;
    if (user == null) {
      _setStatus(AppSessionStatus.signedOut);
      return;
    }

    if (accountState.isLoading || !accountState.hasValue) {
      _setStatus(AppSessionStatus.loading);
      return;
    }

    final account = accountState.value;
    if (account == null) {
      _setStatus(AppSessionStatus.loading);
      return;
    }

    if (account.isParent) {
      _setStatus(AppSessionStatus.parentDashboard);
      return;
    }

    // The account and profile providers do not necessarily switch to a newly
    // signed-in reader in the same frame. Do not interpret the previous
    // profile's onboarding value (including the signed-out `null` value) as
    // belonging to the new user.
    if (activeProfileId != user.uid) {
      _setStatus(AppSessionStatus.loading);
      return;
    }

    if (onboardingState.isLoading || !onboardingState.hasValue) {
      _setStatus(AppSessionStatus.loading);
      return;
    }
    _setStatus(
      onboardingState.value == true
          ? AppSessionStatus.ready
          : AppSessionStatus.needsOnboarding,
    );
  }

  void _setStatus(AppSessionStatus value) {
    if (_status == value) return;
    _status = value;
    notifyListeners();
  }
}

final appSessionProvider = Provider<AppSessionNotifier>((ref) {
  final notifier = AppSessionNotifier();

  void refresh() {
    notifier.update(
      ref.read(authStateProvider),
      ref.read(accountProvider),
      ref.read(activeProfileIdProvider),
      ref.read(activeProfileOnboardingProvider),
    );
  }

  ref.listen(authStateProvider, (_, _) => refresh(), fireImmediately: true);
  ref.listen(accountProvider, (_, _) => refresh(), fireImmediately: true);
  ref.listen(
    activeProfileIdProvider,
    (_, _) => refresh(),
    fireImmediately: true,
  );
  ref.listen(
    activeProfileOnboardingProvider,
    (_, _) => refresh(),
    fireImmediately: true,
  );

  ref.onDispose(notifier.dispose);
  return notifier;
});
