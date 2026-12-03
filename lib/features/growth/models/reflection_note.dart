enum ReflectionSourceType { story, topic }

class ReflectionStoryOption {
  const ReflectionStoryOption({required this.id, required this.title});

  final String id;
  final String title;
}

class ReflectionNote {
  const ReflectionNote({
    required this.id,
    required this.title,
    required this.sourceType,
    required this.sourceLabel,
    required this.text,
    required this.colorValue,
    required this.createdAt,
  });

  final String id;
  final String title;
  final ReflectionSourceType sourceType;
  final String sourceLabel;
  final String text;
  final int colorValue;
  final DateTime createdAt;
}
