import 'package:ai_story_pet/features/connections/models/connection.dart';
import 'package:ai_story_pet/features/connections/presentation/widgets/connection_manager.dart';
import 'package:ai_story_pet/features/connections/providers/connection_providers.dart';
import 'package:ai_story_pet/features/connections/repository/connection_repository.dart';
import 'package:ai_story_pet/features/profile/models/user_profile.dart';
import 'package:ai_story_pet/features/profile/providers/profile_data_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const profile = UserProfile(
    name: 'Jamie Rivera',
    age: 10,
    hobbies: [],
    readingGoals: [],
  );

  testWidgets('a child can review parent requests and send one by email', (
    tester,
  ) async {
    final repository = _FakeConnectionRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectionRepositoryProvider.overrideWithValue(repository),
          userProfileProvider.overrideWithValue(const AsyncData(profile)),
          incomingConnectionRequestsProvider.overrideWithValue(
            AsyncData([
              ConnectionRequest(
                id: 'request-1',
                senderId: 'parent-1',
                recipientId: 'child-1',
                senderName: 'Taylor Rivera',
                recipientName: 'Jamie Rivera',
                senderIsParent: true,
                createdAt: DateTime(2026, 11, 18),
              ),
            ]),
          ),
          outgoingConnectionRequestsProvider.overrideWithValue(
            const AsyncData([]),
          ),
          childLinkProvider.overrideWithValue(const AsyncData(null)),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ConnectionManager(isParent: false),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connection requests'), findsOneWidget);
    expect(find.text('Taylor Rivera'), findsOneWidget);
    expect(find.byTooltip('Accept'), findsOneWidget);
    expect(find.byTooltip('Decline'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('send-connection-request')),
      findsOneWidget,
    );
    expect(find.text('Sent requests'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('send-connection-request')));
    await tester.pumpAndSettle();
    expect(find.text('Connect with a parent'), findsOneWidget);
    expect(find.text('Parent email'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('connection-email-field')),
      'parent@example.com',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Send'));
    await tester.pumpAndSettle();

    expect(repository.sentEmail, 'parent@example.com');
  });

  testWidgets('a connected parent appears for the child', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userProfileProvider.overrideWithValue(const AsyncData(profile)),
          incomingConnectionRequestsProvider.overrideWithValue(
            const AsyncData([]),
          ),
          outgoingConnectionRequestsProvider.overrideWithValue(
            const AsyncData([]),
          ),
          childLinkProvider.overrideWithValue(
            const AsyncData(
              AccountLink(
                childId: 'child-1',
                parentId: 'parent-1',
                childName: 'Jamie Rivera',
                parentName: 'Taylor Rivera',
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ConnectionManager(isParent: false),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Taylor Rivera'), findsOneWidget);
    expect(
      find.text('Parent account • Unlinking unlocks at age 14'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('send-connection-request')), findsNothing);
  });
}

class _FakeConnectionRepository implements ConnectionRepository {
  String? sentEmail;

  @override
  Future<void> sendRequest(String email) async {
    sentEmail = email;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
