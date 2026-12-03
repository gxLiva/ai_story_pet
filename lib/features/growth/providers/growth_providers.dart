import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../account/providers/account_providers.dart';
import '../../profile/providers/user_profile_providers.dart';
import '../../stories/providers/story_providers.dart';
import '../models/growth_data.dart';
import '../models/reflection_note.dart';
import '../repository/growth_repository.dart';
import '../repository/reflection_repository.dart';

final growthRepositoryProvider = Provider<GrowthRepository>((ref) {
  return GrowthRepository(ref.watch(firestoreProvider));
});

final reflectionRepositoryProvider = Provider<ReflectionRepository>((ref) {
  return ReflectionRepository(
    FirestoreReflectionDataSource(ref.watch(firestoreProvider)),
  );
});

final growthReflectionsProvider = StreamProvider<List<ReflectionNote>>((ref) {
  final userId = ref.watch(activeProfileIdProvider);
  if (userId == null) return Stream.value(const []);
  return ref.watch(reflectionRepositoryProvider).watchReflections(userId);
});

final growthReflectionServiceProvider = Provider<GrowthReflectionService>((
  ref,
) {
  return GrowthReflectionService(
    repository: ref.watch(reflectionRepositoryProvider),
    userId: ref.watch(activeProfileIdProvider),
  );
});

final recentReadStoryOptionsProvider = Provider<List<ReflectionStoryOption>>((
  ref,
) {
  final activity = ref.watch(storyActivityProvider).asData?.value;
  if (activity == null) return const [];

  final options = <ReflectionStoryOption>[];
  final seen = <String>{};
  // StoryActivity preserves Firestore's updatedAt descending order.
  for (final progress in activity.items) {
    if (!seen.add(progress.storyId)) continue;
    final story = ref.watch(storyProvider(progress.storyId)).asData?.value;
    if (story == null) continue;
    options.add(ReflectionStoryOption(id: story.id, title: story.title));
  }
  return options;
});

class GrowthReflectionService {
  const GrowthReflectionService({required this.repository, this.userId});

  final ReflectionRepository repository;
  final String? userId;

  Future<void> create({
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) {
    final id = userId;
    if (id == null) throw StateError('Sign in to save a reflection.');
    return repository.createReflection(
      userId: id,
      title: title,
      sourceType: sourceType,
      sourceLabel: sourceLabel,
      text: text,
      colorValue: colorValue,
    );
  }

  Future<void> delete(String reflectionId) {
    final id = userId;
    if (id == null) throw StateError('Sign in to remove a reflection.');
    return repository.deleteReflection(userId: id, reflectionId: reflectionId);
  }

  Future<void> update({
    required String reflectionId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) {
    final id = userId;
    if (id == null) throw StateError('Sign in to update a reflection.');
    return repository.updateReflection(
      userId: id,
      reflectionId: reflectionId,
      title: title,
      sourceType: sourceType,
      sourceLabel: sourceLabel,
      text: text,
      colorValue: colorValue,
    );
  }
}

final growthStoryCompletionsProvider = StreamProvider<List<GrowthCompletion>>((
  ref,
) {
  final userId = ref.watch(activeProfileIdProvider);
  if (userId == null) return Stream.value(const []);
  return ref.watch(growthRepositoryProvider).watchStoryCompletions(userId);
});

final growthPracticeCompletionsProvider =
    StreamProvider<List<GrowthCompletion>>((ref) {
      final userId = ref.watch(activeProfileIdProvider);
      if (userId == null) return Stream.value(const []);
      return ref
          .watch(growthRepositoryProvider)
          .watchPracticeCompletions(userId);
    });

final growthActivitiesProvider = StreamProvider<List<GrowthActivity>>((ref) {
  final userId = ref.watch(activeProfileIdProvider);
  if (userId == null) return Stream.value(const []);
  return ref.watch(growthRepositoryProvider).watchActivities(userId);
});

final growthDashboardProvider = Provider<AsyncValue<GrowthDashboardData>>((
  ref,
) {
  final stories = ref.watch(growthStoryCompletionsProvider);
  final practices = ref.watch(growthPracticeCompletionsProvider);
  final activities = ref.watch(growthActivitiesProvider);

  if (stories.hasError) {
    return AsyncError(stories.error!, stories.stackTrace!);
  }
  if (practices.hasError) {
    return AsyncError(practices.error!, practices.stackTrace!);
  }
  if (!stories.hasValue || !practices.hasValue) {
    return const AsyncLoading();
  }

  // Older deployed Firestore rules may not permit growthActivity yet. The
  // existing completion timestamps still provide a useful, safe fallback.
  final loggedActivities = activities.asData?.value ?? const <GrowthActivity>[];

  return AsyncData(
    GrowthDashboardData.fromRecords(
      stories: stories.value!,
      practices: practices.value!,
      loggedActivities: loggedActivities,
    ),
  );
});
