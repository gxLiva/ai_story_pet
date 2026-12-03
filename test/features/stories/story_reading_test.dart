import 'dart:async';

import 'package:ai_story_pet/features/auth/providers/auth_providers.dart';
import 'package:ai_story_pet/features/account/providers/account_providers.dart';
import 'package:ai_story_pet/features/home/presentation/screens/home_screen.dart';
import 'package:ai_story_pet/features/navigation/presentation/widgets/app_bottom_navigation_bar.dart';
import 'package:ai_story_pet/features/stories/models/story.dart';
import 'package:ai_story_pet/features/stories/presentation/screens/feeling_check_screen.dart';
import 'package:ai_story_pet/features/stories/presentation/screens/story_screen.dart';
import 'package:ai_story_pet/features/stories/providers/story_providers.dart';
import 'package:ai_story_pet/features/stories/repository/story_creation_service.dart';
import 'package:ai_story_pet/features/stories/repository/story_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'test_story_fixture.dart';

void main() {
  late GoRouter router;

  Future<void> pumpReadingApp(
    WidgetTester tester, {
    Story? additionalStory,
    List<Story> sharedStories = const [],
    StoryActivity? activity,
    StoryCreationService? creationService,
    AsyncValue<Story?>? personalizedStoryState,
  }) async {
    router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: '/library',
          builder: (_, _) => const Scaffold(
            body: SizedBox(key: ValueKey('completed-story-library')),
          ),
        ),
        GoRoute(
          path: '/story/:storyId',
          builder: (_, state) =>
              StoryScreen(storyId: pathParameter(state, 'storyId')),
          routes: [
            GoRoute(
              path: 'feeling-check/:checkId',
              builder: (_, state) => FeelingCheckScreen(
                storyId: pathParameter(state, 'storyId'),
                checkId: pathParameter(state, 'checkId'),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          if (creationService != null)
            activeProfileIdProvider.overrideWithValue('reader-1'),
          if (additionalStory != null || sharedStories.isNotEmpty)
            storyRepositoryProvider.overrideWithValue(
              StoryRepository(
                additionalStories: [?additionalStory, ...sharedStories],
              ),
            ),
          if (sharedStories.isNotEmpty)
            sharedStoriesProvider.overrideWith(
              (ref) => Stream.value(sharedStories),
            ),
          if (activity != null)
            storyActivityProvider.overrideWith((ref) => Stream.value(activity)),
          if (creationService != null)
            storyCreationServiceProvider.overrideWithValue(creationService),
          if (personalizedStoryState != null)
            latestPersonalizedStoryProvider.overrideWithValue(
              personalizedStoryState,
            ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('reader renders an arbitrary story fixture by id', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpReadingApp(tester, additionalStory: buildTestStory());
    router.go('/story/$testStoryId');
    await tester.pumpAndSettle();

    expect(find.text('Sam Looks at the Stars'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);
    expect(
      find.text('Sam carried a little telescope into the garden.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('assets/images/lumi_fox.png')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('next-page-button')));
    await tester.pump();

    expect(find.text('2 / 5'), findsOneWidget);
    expect(find.text('curious'), findsOneWidget);
    expect(find.byKey(const ValueKey('feeling-check-prompt')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('assets/images/lumie_celebrate_jump.png')),
      findsOneWidget,
    );

    final lockedNext = tester.widget<IconButton>(
      find.descendant(
        of: find.byKey(const ValueKey('next-page-button')),
        matching: find.byType(IconButton),
      ),
    );
    expect(lockedNext.onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('feeling-check-prompt')));
    await tester.pumpAndSettle();
    final feelingAnswer = find.byKey(
      const ValueKey('answer-sam-feeling-curious'),
    );
    await tester.ensureVisible(feelingAnswer);
    await tester.tap(feelingAnswer);
    final evidenceAnswer = find.byKey(
      const ValueKey('answer-sam-evidence-looked-closer'),
    );
    await tester.ensureVisible(evidenceAnswer);
    await tester.tap(evidenceAnswer);
    await tester.pump();
    final submit = find.byKey(const ValueKey('submit-feeling-check'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('feeling-check-success-overlay')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('next-page-button')));
    await tester.pump();
    expect(find.text('3 / 5'), findsOneWidget);
    expect(
      find.text('Sam found the star and drew it in a notebook.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('assets/images/lumi_fox.png')),
      findsOneWidget,
    );
  });

  testWidgets('unknown story id shows a friendly error', (tester) async {
    await pumpReadingApp(tester);
    router.go('/story/not-a-story');
    await tester.pumpAndSettle();

    expect(find.text('We could not find that story.'), findsOneWidget);
    expect(find.text('Return home'), findsOneWidget);
  });

  testWidgets('ten-page stories render a scrollable progress indicator', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final longStory = Story.fromMap({
      ...testStoryDocument,
      'id': 'long-story',
      'pages': [
        ...(testStoryDocument['pages']! as List<dynamic>),
        for (var index = 6; index <= 10; index++)
          {
            'id': 'long-page-$index',
            'imagePath': 'assets/images/lumi_fox.png',
            'text': 'This is page $index of the longer adventure.',
          },
      ],
    });
    await pumpReadingApp(tester, additionalStory: longStory);
    router.go('/story/long-story');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('story-page-dot-9')), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved personalized story keeps the creation button and opens', (
    tester,
  ) async {
    final personalizedStory = Story.fromMap({
      ...testStoryDocument,
      'id': personalizedStoryId,
      'title': 'My Saved Story',
    });
    await pumpReadingApp(tester, additionalStory: personalizedStory);

    expect(
      find.byKey(const ValueKey('personalized-story-preview')),
      findsOneWidget,
    );
    expect(find.text('My Saved Story'), findsOneWidget);
    expect(find.text('Create a new story'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('personalized-story-preview')),
    );
    await tester.tap(find.byKey(const ValueKey('personalized-story-preview')));
    await tester.pumpAndSettle();

    expect(find.text('My Saved Story'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);
  });

  testWidgets('a new account sees the personalized story empty state', (
    tester,
  ) async {
    await pumpReadingApp(tester, personalizedStoryState: const AsyncData(null));

    expect(
      find.byKey(const ValueKey('personalized-story-empty')),
      findsOneWidget,
    );
    expect(find.text('No stories yet'), findsOneWidget);
    expect(find.text('Create your first story with Lumie!'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('personalized-story-loading')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('personalized-story-error')),
      findsNothing,
    );
  });

  testWidgets('creation card shows loading and a retryable error', (
    tester,
  ) async {
    final creationService = _ControlledStoryCreationService();
    await pumpReadingApp(tester, creationService: creationService);

    final createButton = find.byKey(
      const ValueKey('create-personalized-story-button'),
    );
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pump();

    expect(
      find.byKey(const ValueKey('personalized-story-loading')),
      findsOneWidget,
    );

    creationService.completer.completeError(StateError('offline'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('personalized-story-error')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('retry-personalized-story-button')),
      findsOneWidget,
    );
  });

  testWidgets('Mia card opens a focused reader and navigates pages', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpReadingApp(tester);

    expect(find.text('Made just for you ✨'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('personalized-story-card')),
      findsOneWidget,
    );
    expect(find.text('Create a new story'), findsOneWidget);
    expect(
      tester
          .widget<InkWell>(
            find.byKey(const ValueKey('create-personalized-story-button')),
          )
          .onTap,
      isNotNull,
    );

    final storyCard = find.byKey(const ValueKey('mia-story-card'));
    await tester.ensureVisible(storyCard);
    await tester.tap(storyCard);
    await tester.pumpAndSettle();

    expect(find.text('Mia Joins the Game'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);
    expect(find.byType(AppBottomNavigationBar), findsNothing);

    final previousButton = tester.widget<IconButton>(
      find.descendant(
        of: find.byKey(const ValueKey('previous-page-button')),
        matching: find.byType(IconButton),
      ),
    );
    expect(previousButton.onPressed, isNull);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

    final nextButton = tester.widget<IconButton>(
      find.descendant(
        of: find.byKey(const ValueKey('next-page-button')),
        matching: find.byType(IconButton),
      ),
    );
    final previousShape = previousButton.style!.shape!.resolve({})!;
    final nextShape = nextButton.style!.shape!.resolve({})!;
    expect(
      previousShape,
      isA<RoundedRectangleBorder>().having(
        (shape) => shape.borderRadius,
        'rounded left edge',
        const BorderRadius.only(
          topLeft: Radius.circular(27),
          bottomLeft: Radius.circular(27),
        ),
      ),
    );
    expect(
      nextShape,
      isA<RoundedRectangleBorder>().having(
        (shape) => shape.borderRadius,
        'rounded right edge',
        const BorderRadius.only(
          topRight: Radius.circular(27),
          bottomRight: Radius.circular(27),
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('previous-page-button'))),
      tester.getSize(find.byKey(const ValueKey('next-page-button'))),
    );

    expect(
      tester.getSize(find.byKey(const ValueKey('story-page-dot-1'))),
      const Size(44, 44),
    );
    await tester.tap(find.byKey(const ValueKey('story-page-dot-1')));
    await tester.pump();

    expect(find.text('2 / 5'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('story-page-dot-0')));
    await tester.pump();
    expect(find.text('1 / 5'), findsOneWidget);
  });

  testWidgets(
    'home keeps the latest story and recommends the next unread one',
    (tester) async {
      final firstPublicStory = Story.fromMap({
        ...testStoryDocument,
        'id': 'public-first',
        'title': 'First Public Story',
      });
      final secondPublicStory = Story.fromMap({
        ...testStoryDocument,
        'id': 'public-second',
        'title': 'Second Public Story',
      });
      const activity = StoryActivity([
        StoryProgress(
          storyId: 'public-first',
          state: StoryReadingState(currentPageIndex: 2),
          completed: true,
        ),
        StoryProgress(
          storyId: miaStoryId,
          state: StoryReadingState(currentPageIndex: 4),
          completed: true,
        ),
      ]);

      await pumpReadingApp(
        tester,
        sharedStories: [firstPublicStory, secondPublicStory],
        activity: activity,
      );

      expect(find.text('First Public Story'), findsOneWidget);
      expect(find.text('3 / 5 pages'), findsOneWidget);
      expect(find.text('Next up: Second Public Story 📚'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('start-recommended-story-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Second Public Story'), findsOneWidget);
      expect(find.text('1 / 5'), findsOneWidget);
    },
  );

  testWidgets('Feeling Check blocks progress until both answers are correct', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpReadingApp(tester);
    router.go('/story/$miaStoryId');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('next-page-button')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('next-page-button')));
    await tester.pump();

    expect(find.text('3 / 5'), findsOneWidget);
    expect(find.text('wobbly'), findsOneWidget);
    final storyText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('story-page-text')),
        matching: find.byType(Text),
      ),
    );
    final storySpans = (storyText.textSpan! as TextSpan).children!;
    final highlightedPhrase = storySpans[1] as TextSpan;
    expect(highlightedPhrase.text, 'wobbly');
    expect(highlightedPhrase.style!.decoration, TextDecoration.underline);
    expect(highlightedPhrase.style!.decorationColor, const Color(0xFFFFD59A));

    await tester.tap(find.byKey(const ValueKey('story-page-dot-4')));
    await tester.pump();
    expect(find.text('3 / 5'), findsOneWidget);
    expect(
      find.text('Complete the Feeling Check to unlock this page.'),
      findsOneWidget,
    );

    final lockedNext = tester.widget<IconButton>(
      find.descendant(
        of: find.byKey(const ValueKey('next-page-button')),
        matching: find.byType(IconButton),
      ),
    );
    expect(lockedNext.onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('feeling-check-prompt')));
    await tester.pumpAndSettle();

    expect(find.text('Answer both questions'), findsOneWidget);
    var submitButton = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('submit-feeling-check')),
    );
    expect(submitButton.onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('answer-mia-feeling-happy')));
    final wrongEvidence = find.byKey(
      const ValueKey('answer-mia-evidence-did-not-know'),
    );
    await tester.ensureVisible(wrongEvidence);
    await tester.tap(wrongEvidence);
    await tester.pump();

    final submit = find.byKey(const ValueKey('submit-feeling-check'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();

    expect(
      find.byKey(const ValueKey('feeling-check-feedback')),
      findsOneWidget,
    );
    expect(find.textContaining('that was a thoughtful try'), findsOneWidget);
    expect(find.textContaining('You’ve got this!'), findsOneWidget);

    final correctFeeling = find.byKey(
      const ValueKey('answer-mia-feeling-worried'),
    );
    await tester.ensureVisible(correctFeeling);
    await tester.tap(correctFeeling);
    final correctEvidence = find.byKey(
      const ValueKey('answer-mia-evidence-wobbly-tummy'),
    );
    await tester.ensureVisible(correctEvidence);
    await tester.tap(correctEvidence);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('feeling-check-success-overlay')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('feeling-check-success-image')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('feeling-check-success-message')),
      findsOneWidget,
    );
    expect(find.text('click anywhere to resume reading'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('feeling-check-success-overlay')),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 / 5'), findsOneWidget);
    expect(find.text('Feeling Check complete!'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('next-page-button')));
    await tester.pump();
    expect(find.text('4 / 5'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('next-page-button')));
    await tester.pump();
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    expect(find.byIcon(Icons.pets_rounded), findsOneWidget);

    final finishButton = tester.widget<IconButton>(
      find.descendant(
        of: find.byKey(const ValueKey('next-page-button')),
        matching: find.byType(IconButton),
      ),
    );
    expect(finishButton.tooltip, 'Finish story');
    expect(
      finishButton.style!.foregroundColor!.resolve({}),
      const Color(0xFF6B3E22),
    );
    expect(
      finishButton.style!.backgroundColor!.resolve({}),
      const Color(0xFFF6D98C),
    );

    await tester.tap(find.byKey(const ValueKey('next-page-button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('story-complete-overlay')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('story-complete-image')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('story-complete-message')),
      findsOneWidget,
    );
    expect(find.text('Ready to practice what you learned?'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('practice-completed-story-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('back-to-library-button')),
      findsOneWidget,
    );
    expect(find.text('5 / 5'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('back-to-library-button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('completed-story-library')),
      findsOneWidget,
    );
  });
}

String pathParameter(GoRouterState state, String name) {
  return state.pathParameters[name]!;
}

class _ControlledStoryCreationService implements StoryCreationService {
  final completer = Completer<String>();

  @override
  Future<String> createPersonalizedStory({required String profileId}) =>
      completer.future;
}
