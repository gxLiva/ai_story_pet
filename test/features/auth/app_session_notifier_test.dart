import 'package:ai_story_pet/features/account/models/account.dart';
import 'package:ai_story_pet/features/auth/providers/auth_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const readerAccount = Account(
    name: 'Francis',
    email: 'francis@example.com',
    isParent: false,
  );

  test(
    'waits for the matching reader profile before using onboarding data',
    () {
      final notifier = AppSessionNotifier();
      addTearDown(notifier.dispose);
      final user = _FakeUser('francis-id');

      notifier.update(
        AsyncData<User?>(user),
        const AsyncData<Account?>(readerAccount),
        null,
        const AsyncData<bool?>(null),
      );

      expect(notifier.status, AppSessionStatus.loading);

      notifier.update(
        AsyncData<User?>(user),
        const AsyncData<Account?>(readerAccount),
        'francis-id',
        const AsyncLoading<bool?>(),
      );

      expect(notifier.status, AppSessionStatus.loading);

      notifier.update(
        AsyncData<User?>(user),
        const AsyncData<Account?>(readerAccount),
        'francis-id',
        const AsyncData<bool?>(true),
      );

      expect(notifier.status, AppSessionStatus.ready);
    },
  );

  test('does not use onboarding data from a previous reader', () {
    final notifier = AppSessionNotifier();
    addTearDown(notifier.dispose);

    notifier.update(
      AsyncData<User?>(_FakeUser('francis-id')),
      const AsyncData<Account?>(readerAccount),
      'another-reader-id',
      const AsyncData<bool?>(false),
    );

    expect(notifier.status, AppSessionStatus.loading);
  });
}

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
