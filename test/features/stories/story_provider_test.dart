import 'dart:async';

import 'package:ai_story_pet/features/stories/models/story.dart';
import 'package:ai_story_pet/features/account/providers/account_providers.dart';
import 'package:ai_story_pet/features/stories/repository/story_creation_service.dart';
import 'package:ai_story_pet/features/stories/providers/story_providers.dart';
import 'package:ai_story_pet/features/stories/repository/story_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_story_fixture.dart';

void main() {
  test('repository resolves an arbitrary injected story by id', () {
    final story = buildTestStory();
    final repository = StoryRepository(additionalStories: [story]);

    expect(repository.getLocalStory(testStoryId), same(story));
    expect(repository.getLocalStory('missing-story'), isNull);
  });

  test('repository parses a user story data source document', () async {
    final repository = StoryRepository(
      userStoryDataSource: _FakeUserStoryDataSource(testStoryDocument),
    );

    await expectLater(
      repository.watchUserStory(userId: 'reader-1', storyId: testStoryId),
      emits(
        isA<Story>().having(
          (story) => story.title,
          'title',
          'Sam Looks at the Stars',
        ),
      ),
    );
  });

  test('reading progress is independent for every story and user', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final mia = container.read(storyProvider(miaStoryId)).asData!.value!;
    final fixture = buildTestStory();
    const miaKey = StoryReadingKey(userId: 'reader-1', storyId: miaStoryId);
    const fixtureKey = StoryReadingKey(
      userId: 'reader-1',
      storyId: testStoryId,
    );
    const otherUserKey = StoryReadingKey(
      userId: 'reader-2',
      storyId: miaStoryId,
    );
    final miaReader = container.read(storyReadingProvider(miaKey).notifier);
    final fixtureReader = container.read(
      storyReadingProvider(fixtureKey).notifier,
    );

    miaReader.nextPage(mia);
    fixtureReader.selectAnswer('sam-feeling', 'curious');

    expect(container.read(storyReadingProvider(miaKey)).currentPageIndex, 1);
    expect(
      container.read(storyReadingProvider(miaKey)).selectedAnswers,
      isEmpty,
    );
    expect(
      container.read(storyReadingProvider(fixtureKey)).currentPageIndex,
      0,
    );
    expect(
      container
          .read(storyReadingProvider(fixtureKey))
          .selectedAnswers['sam-feeling'],
      'curious',
    );
    expect(
      container.read(storyReadingProvider(otherUserKey)).currentPageIndex,
      0,
    );
    expect(fixture.pages, hasLength(5));
  });

  test('feeling checks record attempts and choice history', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final story = buildTestStory();
    final check = story.pages[1].feelingCheck!;
    const key = StoryReadingKey(userId: 'reader-1', storyId: testStoryId);
    final reader = container.read(storyReadingProvider(key).notifier);

    reader.selectAnswer('sam-feeling', 'sleepy');
    reader.selectAnswer('sam-evidence', 'went-inside');
    expect(reader.submitFeelingCheck(check), false);
    reader.selectAnswer('sam-feeling', 'curious');
    reader.selectAnswer('sam-evidence', 'looked-closer');
    expect(reader.submitFeelingCheck(check), true);

    final state = container.read(storyReadingProvider(key));
    expect(state.feelingCheckAttempts[check.id], 2);
    expect(state.feelingCheckChoiceHistory['sam-feeling'], [
      'sleepy',
      'curious',
    ]);
    expect(state.completedFeelingCheckIds, contains(check.id));
  });

  test('story creation notifier reports success', () async {
    final service = _FakeStoryCreationService();
    final container = ProviderContainer(
      overrides: [
        activeProfileIdProvider.overrideWithValue('reader-1'),
        storyCreationServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);

    await container.read(personalizedStoryCreationProvider.notifier).create();

    expect(service.callCount, 1);
    expect(container.read(personalizedStoryCreationProvider).isLoading, false);
    expect(container.read(personalizedStoryCreationProvider).hasError, false);
  });

  test('story creation notifier exposes failures for retry UI', () async {
    final container = ProviderContainer(
      overrides: [
        activeProfileIdProvider.overrideWithValue('reader-1'),
        storyCreationServiceProvider.overrideWithValue(
          _FakeStoryCreationService(error: StateError('offline')),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(personalizedStoryCreationProvider.notifier).create();

    expect(container.read(personalizedStoryCreationProvider).hasError, true);
  });
}

class _FakeUserStoryDataSource implements UserStoryDataSource {
  _FakeUserStoryDataSource(this.document);

  final Map<String, dynamic>? document;

  @override
  Stream<Map<String, dynamic>?> watchStory({
    required String userId,
    required String storyId,
  }) {
    return Stream.value(document);
  }
}

class _FakeStoryCreationService implements StoryCreationService {
  _FakeStoryCreationService({this.error});

  final Object? error;
  int callCount = 0;

  @override
  Future<String> createPersonalizedStory({required String profileId}) async {
    callCount++;
    if (error case final error?) throw error;
    return personalizedStoryId;
  }
}
