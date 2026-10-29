enum GrowthActivityType { reading, practice }

class GrowthActivity {
  const GrowthActivity({
    required this.type,
    required this.date,
    required this.storyId,
  });

  final GrowthActivityType type;
  final DateTime date;
  final String storyId;

  String get identity => '${type.name}:${_dateKey(date)}:$storyId';
}

class GrowthCompletion {
  const GrowthCompletion({
    required this.storyId,
    required this.completed,
    this.updatedAt,
  });

  final String storyId;
  final bool completed;
  final DateTime? updatedAt;
}

class GrowthDayActivity {
  const GrowthDayActivity({
    required this.date,
    required this.stories,
    required this.practices,
  });

  final DateTime date;
  final int stories;
  final int practices;

  int get total => stories + practices;
}

class GrowthDashboardData {
  const GrowthDashboardData({
    required this.completedStories,
    required this.completedPractices,
    required this.activities,
  });

  const GrowthDashboardData.empty()
    : completedStories = 0,
      completedPractices = 0,
      activities = const [];

  factory GrowthDashboardData.fromRecords({
    required List<GrowthCompletion> stories,
    required List<GrowthCompletion> practices,
    required List<GrowthActivity> loggedActivities,
  }) {
    final activities = <String, GrowthActivity>{
      for (final activity in loggedActivities) activity.identity: activity,
    };

    // Latest timestamps keep the dashboard useful for accounts created before
    // the daily activity log was introduced.
    for (final record in stories) {
      final date = record.updatedAt;
      if (date == null) continue;
      final activity = GrowthActivity(
        type: GrowthActivityType.reading,
        date: date,
        storyId: record.storyId,
      );
      activities.putIfAbsent(activity.identity, () => activity);
    }
    for (final record in practices) {
      final date = record.updatedAt;
      if (date == null) continue;
      final activity = GrowthActivity(
        type: GrowthActivityType.practice,
        date: date,
        storyId: record.storyId,
      );
      activities.putIfAbsent(activity.identity, () => activity);
    }

    return GrowthDashboardData(
      completedStories: stories.where((record) => record.completed).length,
      completedPractices: practices.where((record) => record.completed).length,
      activities: activities.values.toList(growable: false),
    );
  }

  final int completedStories;
  final int completedPractices;
  final List<GrowthActivity> activities;

  int currentStreak(DateTime now) {
    final activeDays = activities
        .map((activity) => _dateOnly(activity.date))
        .toSet();
    if (activeDays.isEmpty) return 0;

    var cursor = _dateOnly(now);
    // Keep yesterday's streak visible until the current day is over.
    if (!activeDays.contains(cursor)) {
      final yesterday = cursor.subtract(const Duration(days: 1));
      if (!activeDays.contains(yesterday)) return 0;
      cursor = yesterday;
    }

    var streak = 0;
    while (activeDays.contains(cursor)) {
      streak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  List<GrowthDayActivity> monthlyActivity(DateTime month) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final storyIds = <int, Set<String>>{};
    final practiceIds = <int, Set<String>>{};
    for (final activity in activities) {
      final date = _dateOnly(activity.date);
      if (date.year != month.year || date.month != month.month) continue;
      final target = activity.type == GrowthActivityType.reading
          ? storyIds
          : practiceIds;
      target.putIfAbsent(date.day, () => <String>{}).add(activity.storyId);
    }

    return List.generate(daysInMonth, (index) {
      final day = index + 1;
      return GrowthDayActivity(
        date: DateTime(month.year, month.month, day),
        stories: storyIds[day]?.length ?? 0,
        practices: practiceIds[day]?.length ?? 0,
      );
    }, growable: false);
  }
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String _dateKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
