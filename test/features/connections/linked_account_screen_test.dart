import 'package:ai_story_pet/features/connections/models/connection.dart';
import 'package:ai_story_pet/features/connections/presentation/screens/linked_account_screen.dart';
import 'package:ai_story_pet/features/connections/providers/connection_providers.dart';
import 'package:ai_story_pet/features/profile/models/user_profile.dart';
import 'package:ai_story_pet/features/profile/providers/profile_data_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../stories/test_story_fixture.dart';

void main() {
  const childId = 'child-1';
  const profile = UserProfile(
    name: 'Jamie',
    age: 10,
    gender: 'Female',
    hobbies: ['Drawing'],
    readingGoals: ['Read every day'],
  );

  LinkedAccountOverview overview() => LinkedAccountOverview(
    personalizedStories: const [],
    sharedStories: [buildTestStory().toMap()],
    readingProgress: const [
      {
        'id': testStoryId,
        'storyId': testStoryId,
        'currentPageIndex': 4,
        'completed': true,
        'completedFeelingCheckIds': ['sam-curious-check'],
        'selectedAnswers': {
          'sam-feeling': 'curious',
          'sam-evidence': 'looked-closer',
        },
        'feelingCheckAttempts': {'sam-curious-check': 2},
        'feelingCheckChoiceHistory': {
          'sam-feeling': ['sleepy', 'curious'],
          'sam-evidence': ['went-inside', 'looked-closer'],
        },
      },
    ],
    practiceProgress: const [],
    growthActivities: const [
      {'type': 'reading', 'localDateKey': '2026-11-18'},
    ],
    reflections: const [
      {'title': 'A brave choice', 'text': 'I asked for help.'},
    ],
  );

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          linkedUserProfileProvider(
            childId,
          ).overrideWithValue(const AsyncData(profile)),
          linkedAccountOverviewProvider(
            childId,
          ).overrideWithValue(AsyncData(overview())),
        ],
        child: const MaterialApp(home: LinkedAccountScreen(childId: childId)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows mobile recent stories and child activity sections', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.byKey(const ValueKey('parent-recent-stories')), findsOneWidget);
    expect(find.text('Sam Looks at the Stars'), findsOneWidget);

    await tester.tap(find.text('Growth'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('parent-growth-activity')),
      findsOneWidget,
    );
    expect(find.text('A brave choice'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('parent-child-settings')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('save-linked-profile-settings')),
      findsOneWidget,
    );
  });

  testWidgets(
    'reviews story content, feeling choices, and incomplete exercise',
    (tester) async {
      await pumpScreen(tester);
      await tester.tap(
        find.byKey(const ValueKey('parent-recent-story-$testStoryId')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('parent-read-only-story')),
        findsOneWidget,
      );
      expect(
        find.text('Sam carried a little telescope into the garden.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Feelings'));
      await tester.pumpAndSettle();
      expect(find.text('2 attempts'), findsOneWidget);
      expect(find.textContaining('Choice history:'), findsNWidgets(2));

      await tester.tap(find.text('Exercises'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'The child has not completed the exercises for this story yet.',
        ),
        findsOneWidget,
      );
    },
  );
}
