import 'package:ai_story_pet/features/growth/models/growth_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GrowthDashboardData', () {
    final now = DateTime(2026, 10, 28, 12);

    test('groups monthly reading and practice activity by day', () {
      final data = GrowthDashboardData(
        completedStories: 2,
        completedPractices: 1,
        activities: [
          GrowthActivity(
            type: GrowthActivityType.reading,
            date: DateTime(2026, 10, 28),
            storyId: 'one',
          ),
          GrowthActivity(
            type: GrowthActivityType.reading,
            date: DateTime(2026, 10, 28),
            storyId: 'two',
          ),
          GrowthActivity(
            type: GrowthActivityType.practice,
            date: DateTime(2026, 10, 28),
            storyId: 'one',
          ),
          GrowthActivity(
            type: GrowthActivityType.practice,
            date: DateTime(2026, 9, 28),
            storyId: 'outside-month',
          ),
        ],
      );

      final month = data.monthlyActivity(now);
      expect(month, hasLength(31));
      expect(month[27].stories, 2);
      expect(month[27].practices, 1);
      expect(month[27].total, 3);
      expect(month.where((day) => day.total > 0), hasLength(1));
    });

    test('streak includes reading and practice and can end yesterday', () {
      final data = GrowthDashboardData(
        completedStories: 0,
        completedPractices: 0,
        activities: [
          GrowthActivity(
            type: GrowthActivityType.reading,
            date: DateTime(2026, 10, 27),
            storyId: 'one',
          ),
          GrowthActivity(
            type: GrowthActivityType.practice,
            date: DateTime(2026, 10, 26),
            storyId: 'two',
          ),
          GrowthActivity(
            type: GrowthActivityType.reading,
            date: DateTime(2026, 10, 25),
            storyId: 'three',
          ),
        ],
      );

      expect(data.currentStreak(now), 3);
    });

    test('deduplicates a legacy timestamp and logged daily activity', () {
      final data = GrowthDashboardData.fromRecords(
        stories: [
          GrowthCompletion(
            storyId: 'one',
            completed: true,
            updatedAt: DateTime(2026, 10, 28),
          ),
        ],
        practices: const [],
        loggedActivities: [
          GrowthActivity(
            type: GrowthActivityType.reading,
            date: DateTime(2026, 10, 28),
            storyId: 'one',
          ),
        ],
      );

      expect(data.completedStories, 1);
      expect(data.activities, hasLength(1));
    });
  });
}
