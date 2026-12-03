import 'package:ai_story_pet/features/growth/models/reflection_note.dart';
import 'package:ai_story_pet/features/growth/repository/reflection_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses stored reflections and preserves their creation time', () async {
    final createdAt = DateTime(2026, 10, 28, 19, 14);
    final repository = ReflectionRepository(
      _StoredReflectionDataSource([
        {
          'id': 'note-1',
          'title': 'Brave steps',
          'sourceType': 'topic',
          'sourceLabel': 'Courage',
          'text': 'Small steps can still be brave.',
          'colorValue': 0xFFCDB7F6,
          'createdAt': createdAt,
        },
      ]),
    );

    final notes = await repository.watchReflections('reader-1').first;

    expect(notes, hasLength(1));
    expect(notes.single.id, 'note-1');
    expect(notes.single.title, 'Brave steps');
    expect(notes.single.sourceType, ReflectionSourceType.topic);
    expect(notes.single.createdAt, createdAt);
  });
}

class _StoredReflectionDataSource implements ReflectionDataSource {
  _StoredReflectionDataSource(this.documents);

  final List<Map<String, dynamic>> documents;

  @override
  Stream<List<Map<String, dynamic>>> watchReflections(String userId) {
    return Stream.value(documents);
  }

  @override
  Future<void> createReflection({
    required String userId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) async {}

  @override
  Future<void> updateReflection({
    required String userId,
    required String reflectionId,
    required String title,
    required ReflectionSourceType sourceType,
    required String sourceLabel,
    required String text,
    required int colorValue,
  }) async {}

  @override
  Future<void> deleteReflection({
    required String userId,
    required String reflectionId,
  }) async {}
}
