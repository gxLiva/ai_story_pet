import 'dart:ui';

import 'package:ai_story_pet/features/growth/models/growth_data.dart';
import 'package:ai_story_pet/features/growth/models/reflection_note.dart';
import 'package:ai_story_pet/features/growth/presentation/screens/growth_screen.dart';
import 'package:ai_story_pet/features/growth/providers/growth_providers.dart';
import 'package:ai_story_pet/features/growth/repository/reflection_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows monthly heat map, activity tooltip, totals, and streak', (
    tester,
  ) async {
    final now = DateTime(2026, 10, 28);
    final data = GrowthDashboardData(
      completedStories: 8,
      completedPractices: 4,
      activities: [
        GrowthActivity(
          type: GrowthActivityType.reading,
          date: now,
          storyId: 'today',
        ),
        GrowthActivity(
          type: GrowthActivityType.practice,
          date: now.subtract(const Duration(days: 1)),
          storyId: 'yesterday',
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          growthDashboardProvider.overrideWithValue(AsyncData(data)),
          growthReflectionsProvider.overrideWithValue(const AsyncData([])),
          recentReadStoryOptionsProvider.overrideWithValue(const []),
        ],
        child: MaterialApp(home: GrowthScreen(now: now)),
      ),
    );

    expect(
      find.byKey(const ValueKey('growth-activity-heatmap')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('growth-day-2026-10-28')), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Tooltip &&
            widget.triggerMode == TooltipTriggerMode.longPress,
      ),
      findsNWidgets(2),
    );
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('growth-day-2026-10-16')),
        matching: find.byType(Tooltip),
      ),
      findsNothing,
    );
    final emptyDay = tester.widget<InkWell>(
      find.byKey(const ValueKey('growth-day-2026-10-16')),
    );
    expect(
      emptyDay.overlayColor?.resolve({WidgetState.hovered}),
      Colors.transparent,
    );
    final dayTooltip = tester.widget<Tooltip>(
      find.ancestor(
        of: find.byKey(const ValueKey('growth-day-2026-10-28')),
        matching: find.byType(Tooltip),
      ),
    );
    expect(dayTooltip.message, 'October 28, 2026\n1 story • 0 practices');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(
      tester.getCenter(find.byKey(const ValueKey('growth-day-2026-10-28'))),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(dayTooltip.message!), findsOneWidget);
    await mouse.removePointer();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('stories-completed-card')),
        matching: find.text('8'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('practices-completed-card')),
        matching: find.text('4'),
      ),
      findsOneWidget,
    );
    expect(find.text('2d'), findsOneWidget);
    expect(find.text('October 2026'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('growth-day-2026-10-28')),
        matching: find.text('28'),
      ),
      findsOneWidget,
    );
    expect(find.text('Less'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    expect(find.text('Week'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('growth-previous-month')));
    await tester.pump();
    expect(find.text('September 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('growth-day-2026-09-30')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('growth-next-month')));
    await tester.pump();
    expect(find.text('October 2026'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('growth-day-2026-10-28')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('growth-day-details')), findsOneWidget);
    expect(find.text('October 28, 2026'), findsOneWidget);
    expect(find.text('1 activity recorded'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('growth-day-details-stories')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('growth-day-details-practices')),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('falls back to progress when activity history is unavailable', (
    tester,
  ) async {
    final now = DateTime(2026, 10, 28);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          growthStoryCompletionsProvider.overrideWith(
            (ref) => Stream.value([
              GrowthCompletion(
                storyId: 'story',
                completed: true,
                updatedAt: now,
              ),
            ]),
          ),
          growthPracticeCompletionsProvider.overrideWith(
            (ref) => Stream.value(const []),
          ),
          growthActivitiesProvider.overrideWith(
            (ref) =>
                Stream.error(Exception('growthActivity permission denied')),
          ),
          growthReflectionsProvider.overrideWithValue(const AsyncData([])),
          recentReadStoryOptionsProvider.overrideWithValue(const []),
        ],
        child: MaterialApp(home: GrowthScreen(now: now)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('growth-screen')), findsOneWidget);
    expect(find.text('We could not load your growth yet.'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('stories-completed-card')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('creates a persistent reflection from the add note flow', (
    tester,
  ) async {
    final dataSource = _FakeReflectionDataSource();
    final service = GrowthReflectionService(
      repository: ReflectionRepository(dataSource),
      userId: 'reader-1',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          growthDashboardProvider.overrideWithValue(
            const AsyncData(GrowthDashboardData.empty()),
          ),
          growthReflectionsProvider.overrideWithValue(const AsyncData([])),
          growthReflectionServiceProvider.overrideWithValue(service),
          recentReadStoryOptionsProvider.overrideWithValue(const [
            ReflectionStoryOption(
              id: 'recent-story',
              title: 'Most Recent Story',
            ),
            ReflectionStoryOption(id: 'older-story', title: 'Older Story'),
          ]),
        ],
        child: MaterialApp(home: GrowthScreen(now: DateTime(2026, 10, 28))),
      ),
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('add-reflection-button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('add-reflection-button')));
    await tester.pumpAndSettle();
    expect(
      tester
          .getTopLeft(find.byKey(const ValueKey('reflection-title-field')))
          .dy,
      lessThan(
        tester
            .getTopLeft(find.byKey(const ValueKey('reflection-text-field')))
            .dy,
      ),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('reflection-text-field'))).dy,
      lessThan(
        tester
            .getTopLeft(find.byType(SegmentedButton<ReflectionSourceType>))
            .dy,
      ),
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('reflection-source-dropdown')),
    );
    await tester.tap(find.byKey(const ValueKey('reflection-source-dropdown')));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Most Recent Story')).dy,
      lessThan(tester.getTopLeft(find.text('Older Story')).dy),
    );
    await tester.tap(find.text('Most Recent Story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Topic'));
    await tester.pump();
    await tester.ensureVisible(
      find.byKey(const ValueKey('reflection-source-dropdown')),
    );
    await tester.tap(find.byKey(const ValueKey('reflection-source-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom topic…').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('reflection-custom-topic-field')),
      'Speaking up',
    );
    await tester.ensureVisible(
      find.byKey(ValueKey('reflection-color-${0xFFD4BEF7}')),
    );
    await tester.tap(find.byKey(ValueKey('reflection-color-${0xFFD4BEF7}')));
    await tester.pump(const Duration(milliseconds: 250));
    final editor = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('reflection-sticky-editor')),
    );
    expect(
      (editor.decoration! as BoxDecoration).color,
      const Color(0xFFD4BEF7),
    );
    final sourceToggle = tester.widget<SegmentedButton<ReflectionSourceType>>(
      find.byType(SegmentedButton<ReflectionSourceType>),
    );
    expect(
      sourceToggle.style!.backgroundColor!.resolve({WidgetState.selected}),
      isNot(const Color(0xFF7561E8)),
    );
    await tester.enterText(
      find.byKey(const ValueKey('reflection-title-field')),
      'A brave first step',
    );
    await tester.enterText(
      find.byKey(const ValueKey('reflection-text-field')),
      'Trying one small step can help me feel brave.',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-reflection-button')),
    );
    await tester.tap(find.byKey(const ValueKey('save-reflection-button')));
    await tester.pumpAndSettle();

    expect(dataSource.createdSourceType, ReflectionSourceType.topic);
    expect(dataSource.createdTitle, 'A brave first step');
    expect(dataSource.createdSourceLabel, 'Speaking up');
    expect(
      dataSource.createdText,
      'Trying one small step can help me feel brave.',
    );
    expect(find.text('Add a reflection'), findsNothing);
  });

  testWidgets('shows saved notes and removes one after confirmation', (
    tester,
  ) async {
    final dataSource = _FakeReflectionDataSource();
    final service = GrowthReflectionService(
      repository: ReflectionRepository(dataSource),
      userId: 'reader-1',
    );
    final note = ReflectionNote(
      id: 'note-1',
      title: 'Asking to join',
      sourceType: ReflectionSourceType.story,
      sourceLabel: 'Mia Joins the Game',
      text: 'Mia showed me that asking to join can be brave.',
      colorValue: 0xFFFFD978,
      createdAt: DateTime(2026, 10, 28, 19, 14),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          growthDashboardProvider.overrideWithValue(
            const AsyncData(GrowthDashboardData.empty()),
          ),
          growthReflectionsProvider.overrideWithValue(AsyncData([note])),
          growthReflectionServiceProvider.overrideWithValue(service),
          recentReadStoryOptionsProvider.overrideWithValue(const []),
        ],
        child: MaterialApp(home: GrowthScreen(now: DateTime(2026, 10, 28))),
      ),
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('reflection-note-note-1')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Mia Joins the Game'), findsOneWidget);
    expect(find.text('Oct 28, 2026 • 7:14 PM'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('reflection-menu-note-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete note'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete-reflection')));
    await tester.pumpAndSettle();

    expect(dataSource.deletedReflectionId, 'note-1');
  });

  testWidgets('shows only four recent notes and offers the full board', (
    tester,
  ) async {
    final notes = List.generate(
      5,
      (index) => ReflectionNote(
        id: 'note-$index',
        title: 'Note $index',
        sourceType: ReflectionSourceType.topic,
        sourceLabel: 'Courage',
        text: 'Reflection $index',
        colorValue: 0xFFFFE59B,
        createdAt: DateTime(2026, 10, 28 - index),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          growthDashboardProvider.overrideWithValue(
            const AsyncData(GrowthDashboardData.empty()),
          ),
          growthReflectionsProvider.overrideWithValue(AsyncData(notes)),
          recentReadStoryOptionsProvider.overrideWithValue(const []),
        ],
        child: MaterialApp(home: GrowthScreen(now: DateTime(2026, 10, 28))),
      ),
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('show-all-reflections-button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(
      find.byKey(const ValueKey('reflection-note-note-0')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('reflection-note-note-3')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('reflection-note-note-4')), findsNothing);
    expect(
      find.byKey(const ValueKey('show-all-reflections-button')),
      findsOneWidget,
    );
  });

  testWidgets('edits an existing reflection', (tester) async {
    final dataSource = _FakeReflectionDataSource();
    final service = GrowthReflectionService(
      repository: ReflectionRepository(dataSource),
      userId: 'reader-1',
    );
    final note = ReflectionNote(
      id: 'note-1',
      title: 'My thought',
      sourceType: ReflectionSourceType.topic,
      sourceLabel: 'Courage',
      text: 'My first thought.',
      colorValue: 0xFFFFE59B,
      createdAt: DateTime(2026, 10, 28),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          growthDashboardProvider.overrideWithValue(
            const AsyncData(GrowthDashboardData.empty()),
          ),
          growthReflectionsProvider.overrideWithValue(AsyncData([note])),
          growthReflectionServiceProvider.overrideWithValue(service),
          recentReadStoryOptionsProvider.overrideWithValue(const []),
        ],
        child: MaterialApp(home: GrowthScreen(now: DateTime(2026, 10, 28))),
      ),
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('reflection-note-note-1')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('reflection-menu-note-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit note'));
    await tester.pumpAndSettle();

    expect(find.text('Edit reflection'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('reflection-title-field')),
      'My updated title',
    );
    await tester.enterText(
      find.byKey(const ValueKey('reflection-text-field')),
      'My updated thought.',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-reflection-button')),
    );
    await tester.tap(find.byKey(const ValueKey('save-reflection-button')));
    await tester.pumpAndSettle();

    expect(dataSource.updatedReflectionId, 'note-1');
    expect(dataSource.updatedTitle, 'My updated title');
    expect(dataSource.updatedText, 'My updated thought.');
  });
}

class _FakeReflectionDataSource implements ReflectionDataSource {
  ReflectionSourceType? createdSourceType;
  String? createdTitle;
  String? createdSourceLabel;
  String? createdText;
  int? createdColorValue;
  String? deletedReflectionId;
  String? updatedReflectionId;
  String? updatedTitle;
  String? updatedText;

  @override
  Stream<List<Map<String, dynamic>>> watchReflections(String userId) {
    return Stream.value(const []);
  }

  @override
  Future<void> createReflection({
    required String userId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) async {
    createdTitle = title;
    createdSourceType = sourceType;
    createdSourceLabel = sourceLabel;
    createdText = text;
    createdColorValue = colorValue;
  }

  @override
  Future<void> updateReflection({
    required String userId,
    required String reflectionId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) async {
    updatedReflectionId = reflectionId;
    updatedTitle = title;
    updatedText = text;
  }

  @override
  Future<void> deleteReflection({
    required String userId,
    required String reflectionId,
  }) async {
    deletedReflectionId = reflectionId;
  }
}
