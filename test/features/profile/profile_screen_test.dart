import 'package:ai_story_pet/features/auth/providers/auth_providers.dart';
import 'package:ai_story_pet/features/auth/repository/auth_repository.dart';
import 'package:ai_story_pet/features/profile/models/user_profile.dart';
import 'package:ai_story_pet/features/profile/presentation/screens/profile_screen.dart';
import 'package:ai_story_pet/features/profile/providers/profile_data_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  const profile = UserProfile(
    name: 'Jamie Rivera',
    age: 10,
    avatarKey: 'reader',
    hobbies: ['Writing', 'Hiking'],
    readingGoals: ['Read every day'],
  );

  GoRouter buildRouter() {
    return GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
          routes: [
            GoRoute(
              path: 'interests',
              builder: (context, state) => const ProfileInterestsScreen(),
            ),
            GoRoute(
              path: 'settings',
              builder: (context, state) =>
                  const Scaffold(body: ProfileSettingsScreen()),
            ),
            GoRoute(
              path: 'lumie',
              builder: (context, state) => const LumieScreen(),
            ),
          ],
        ),
      ],
    );
  }

  Future<_FakeAuthRepository> pumpProfile(WidgetTester tester) async {
    final router = buildRouter();
    final authRepository = _FakeAuthRepository();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          currentUserProvider.overrideWithValue(
            _FakeUser(uid: 'child-1', email: 'jamie@example.com'),
          ),
          userProfileProvider.overrideWithValue(const AsyncData(profile)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return authRepository;
  }

  testWidgets(
    'shows profile identity, Lumie, hobbies, and goals without stats',
    (tester) async {
      await pumpProfile(tester);

      expect(find.byKey(const ValueKey('profile-screen')), findsOneWidget);
      expect(find.text('Jamie Rivera'), findsOneWidget);
      expect(find.text('Age 10'), findsOneWidget);
      expect(find.text('Lumie'), findsOneWidget);
      expect(find.text('Writing • Hiking'), findsOneWidget);
      expect(find.text('Read every day'), findsOneWidget);
      expect(find.text('Stories'), findsNothing);
      expect(find.text('Practices'), findsNothing);
      expect(
        find.byKey(const ValueKey('profile-parent-connection-card')),
        findsNothing,
      );
    },
  );

  testWidgets('opens the Lumie destination and interest editor', (
    tester,
  ) async {
    await pumpProfile(tester);

    await tester.tap(find.byKey(const ValueKey('profile-lumie-button')));
    await tester.pumpAndSettle();
    expect(find.text('Lumie’s page is coming soon'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('open-profile-interests-button')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(
      find.byKey(const ValueKey('open-profile-interests-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hobbies & Reading Goals'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('save-profile-interests-button')),
      findsOneWidget,
    );
  });

  testWidgets('opens settings and asks for confirmation before logout', (
    tester,
  ) async {
    await pumpProfile(tester);

    await tester.tap(find.byKey(const ValueKey('profile-settings-button')));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-name-field')), findsOneWidget);
    expect(find.byKey(const ValueKey('account-email-button')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('account-password-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('profile-connections-button')),
      findsOneWidget,
    );
    expect(find.text('Color scheme'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('profile-logout-button')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('profile-logout-button')));
    await tester.pumpAndSettle();

    expect(find.text('Log out?'), findsOneWidget);
    expect(find.text('Are you sure you want to log out?'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('confirm-profile-logout')),
      findsOneWidget,
    );
  });

  testWidgets('changes email through a verification request', (tester) async {
    final authRepository = await pumpProfile(tester);
    await tester.tap(find.byKey(const ValueKey('profile-settings-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('account-email-button')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('account-email-button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('new-email-field')),
      'new-jamie@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('email-current-password-field')),
      'old-password',
    );
    await tester.tap(find.byKey(const ValueKey('send-email-change-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(authRepository.requestedEmail, 'new-jamie@example.com');
    expect(authRepository.currentPassword, 'old-password');
    expect(
      find.text('Verification sent to new-jamie@example.com.'),
      findsOneWidget,
    );
  });

  testWidgets('changes password after confirming it', (tester) async {
    final authRepository = await pumpProfile(tester);
    await tester.tap(find.byKey(const ValueKey('profile-settings-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('account-password-button')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('account-password-button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('password-current-field')),
      'old-password',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-password-field')),
      'new-password',
    );
    await tester.enterText(
      find.byKey(const ValueKey('confirm-password-field')),
      'new-password',
    );
    await tester.tap(find.byKey(const ValueKey('change-password-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(authRepository.currentPassword, 'old-password');
    expect(authRepository.newPassword, 'new-password');
    expect(find.text('Password updated.'), findsOneWidget);
  });
}

class _FakeUser implements User {
  _FakeUser({required this.uid, required this.email});

  @override
  final String uid;

  @override
  final String email;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthRepository implements AuthRepository {
  String? requestedEmail;
  String? currentPassword;
  String? newPassword;

  @override
  Future<void> requestEmailChange({
    required String newEmail,
    required String currentPassword,
  }) async {
    requestedEmail = newEmail;
    this.currentPassword = currentPassword;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    this.currentPassword = currentPassword;
    this.newPassword = newPassword;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
