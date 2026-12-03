import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../profile/models/user_profile.dart';
import '../../../profile/providers/profile_data_providers.dart';
import '../../../profile/providers/user_profile_providers.dart';
import '../../../stories/models/story.dart';
import '../../../stories/presentation/widgets/story_image.dart';
import '../../models/connection.dart';
import '../../providers/connection_providers.dart';

const _background = Color(0xFFF8F2FF);
const _ink = Color(0xFF181525);
const _muted = Color(0xFF777184);
const _purple = Color(0xFF7259DC);

class LinkedAccountScreen extends ConsumerStatefulWidget {
  const LinkedAccountScreen({super.key, required this.childId});

  final String childId;

  @override
  ConsumerState<LinkedAccountScreen> createState() =>
      _LinkedAccountScreenState();
}

class _LinkedAccountScreenState extends ConsumerState<LinkedAccountScreen> {
  var _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(linkedUserProfileProvider(widget.childId));
    final overview = ref.watch(linkedAccountOverviewProvider(widget.childId));
    final childName = profile.asData?.value?.name ?? 'Child';

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$childName’s profile',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const Text(
              'Parent view',
              style: TextStyle(
                color: _purple,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (value) {
          setState(() => _selectedIndex = value);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_stories_rounded),
            label: 'Stories',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_rounded),
            label: 'Growth',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const _CenteredMessage('We could not load this child profile.'),
        data: (value) => value == null
            ? const _CenteredMessage('This child profile is unavailable.')
            : overview.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => const _CenteredMessage(
                  'We could not load this child’s activity.',
                ),
                data: (data) => IndexedStack(
                  index: _selectedIndex,
                  children: [
                    _RecentStoriesTab(profile: value, overview: data),
                    _GrowthActivityTab(overview: data),
                    _ChildSettingsTab(childId: widget.childId, profile: value),
                  ],
                ),
              ),
      ),
    );
  }
}

class _RecentStoriesTab extends StatelessWidget {
  const _RecentStoriesTab({required this.profile, required this.overview});

  final UserProfile profile;
  final LinkedAccountOverview overview;

  @override
  Widget build(BuildContext context) {
    final stories = _storyCatalog(overview);
    final practices = {
      for (final item in overview.practiceProgress)
        if (_string(item['storyId']).isNotEmpty) _string(item['storyId']): item,
    };
    final recent = <_RecentStory>[];
    for (final progress in overview.readingProgress) {
      final storyId = _string(progress['storyId']).isNotEmpty
          ? _string(progress['storyId'])
          : _string(progress['id']);
      final story = stories[storyId];
      if (story != null) {
        recent.add(
          _RecentStory(
            story: story,
            progress: progress,
            practice: practices[storyId],
          ),
        );
      }
    }

    return ListView(
      key: const ValueKey('parent-recent-stories'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        _ParentViewBanner(name: profile.name),
        const SizedBox(height: 22),
        const Text(
          'Recently read stories',
          style: TextStyle(
            color: _ink,
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Open a story to read it or review feeling checks and exercises.',
          style: TextStyle(color: _muted, height: 1.35),
        ),
        const SizedBox(height: 18),
        if (recent.isEmpty)
          const _EmptyCard('No recently read stories yet.')
        else
          ...recent.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _RecentStoryCard(
                item: item,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _ParentStoryDetail(item: item),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _ParentViewBanner extends StatelessWidget {
  const _ParentViewBanner({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('parent-view-banner'),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFEAE3FF),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        const Icon(Icons.visibility_rounded, color: _purple),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Viewing $name’s activity. Child actions are read-only.',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _RecentStoryCard extends StatelessWidget {
  const _RecentStoryCard({required this.item, required this.onTap});

  final _RecentStory item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final currentPage = _int(item.progress['currentPageIndex']) + 1;
    final completed = item.progress['completed'] == true;
    final pageCount = item.story.pages.length;
    final progress = completed
        ? 1.0
        : (currentPage / pageCount).clamp(0.0, 1.0);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        key: ValueKey('parent-recent-story-${item.story.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                height: 116,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: StoryImage(path: item.story.coverImagePath),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.story.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${_relativeTime(item.progress)} • '
                      '${completed ? 'Completed' : '$currentPage of $pageCount pages'}',
                      style: const TextStyle(color: _muted, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(10),
                      backgroundColor: const Color(0xFFEAE5F3),
                      color: _purple,
                    ),
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        Icon(
                          Icons.visibility_rounded,
                          size: 17,
                          color: _purple,
                        ),
                        SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Review activity',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _purple,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _purple),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParentStoryDetail extends StatelessWidget {
  const _ParentStoryDetail({required this.item});
  final _RecentStory item;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: _background,
          title: Text(
            item.story.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Story'),
              Tab(text: 'Feelings'),
              Tab(text: 'Exercises'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ReadOnlyStory(story: item.story),
            _FeelingCheckReview(story: item.story, progress: item.progress),
            _ExerciseReview(story: item.story, practice: item.practice),
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyStory extends StatefulWidget {
  const _ReadOnlyStory({required this.story});
  final Story story;

  @override
  State<_ReadOnlyStory> createState() => _ReadOnlyStoryState();
}

class _ReadOnlyStoryState extends State<_ReadOnlyStory> {
  var _pageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final page = widget.story.pages[_pageIndex];
    return ListView(
      key: const ValueKey('parent-read-only-story'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const _ReadOnlyBanner(
          'Reading here does not change the child’s progress.',
        ),
        const SizedBox(height: 16),
        AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: StoryImage(path: page.imagePath),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          page.text,
          style: const TextStyle(color: _ink, fontSize: 19, height: 1.5),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'Previous page',
              onPressed: _pageIndex == 0
                  ? null
                  : () => setState(() => _pageIndex -= 1),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            Expanded(
              child: Text(
                '${_pageIndex + 1} / ${widget.story.pages.length}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            IconButton.filled(
              tooltip: 'Next page',
              onPressed: _pageIndex >= widget.story.pages.length - 1
                  ? null
                  : () => setState(() => _pageIndex += 1),
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
          ],
        ),
      ],
    );
  }
}

class _FeelingCheckReview extends StatelessWidget {
  const _FeelingCheckReview({required this.story, required this.progress});

  final Story story;
  final Map<String, dynamic> progress;

  @override
  Widget build(BuildContext context) {
    final completed = _stringSet(progress['completedFeelingCheckIds']);
    final selected = _stringMap(progress['selectedAnswers']);
    final attempts = _intMap(progress['feelingCheckAttempts']);
    final history = _stringListMap(progress['feelingCheckChoiceHistory']);
    final checks = story.pages
        .map((page) => page.feelingCheck)
        .whereType<FeelingCheck>()
        .toList(growable: false);

    return ListView(
      key: const ValueKey('parent-feeling-check-review'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const _ReadOnlyBanner('Feeling-check responses are view-only.'),
        const SizedBox(height: 16),
        if (checks.isEmpty)
          const _EmptyCard('This story does not have a feeling check.')
        else
          ...checks.map((check) {
            if (!completed.contains(check.id)) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _EmptyCard(
                  'The child has not completed “${check.title}” yet.',
                ),
              );
            }
            final attemptCount = attempts[check.id] ?? 1;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      check.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$attemptCount ${attemptCount == 1 ? 'attempt' : 'attempts'}',
                      style: const TextStyle(color: _purple),
                    ),
                    const Divider(height: 24),
                    for (final question in check.questions) ...[
                      Text(
                        question.prompt,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Latest choice: ${_choiceLabel(question, selected[question.id])}',
                      ),
                      if ((history[question.id]?.length ?? 0) > 1)
                        Text(
                          'Choice history: ${history[question.id]!.map((id) => _choiceLabel(question, id)).join(' → ')}',
                          style: const TextStyle(color: _muted),
                        ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _ExerciseReview extends StatelessWidget {
  const _ExerciseReview({required this.story, required this.practice});

  final Story story;
  final Map<String, dynamic>? practice;

  @override
  Widget build(BuildContext context) {
    final completed = practice?['completed'] == true;
    final selectedId = _string(practice?['selectedActionId']);
    final scenario = story.practiceScenario;
    PracticeAction? selected;
    for (final action in scenario.actions) {
      if (action.id == selectedId) selected = action;
    }

    return ListView(
      key: const ValueKey('parent-exercise-review'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const _ReadOnlyBanner('Exercise responses are view-only.'),
        const SizedBox(height: 16),
        if (!completed || selected == null)
          const _EmptyCard(
            'The child has not completed the exercises for this story yet.',
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    scenario.prompt,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${selected.emoji} ${selected.label}',
                    style: const TextStyle(
                      color: _purple,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(selected.feedback),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _GrowthActivityTab extends StatelessWidget {
  const _GrowthActivityTab({required this.overview});
  final LinkedAccountOverview overview;

  @override
  Widget build(BuildContext context) {
    final streak = _activityStreak(overview.growthActivities);
    return ListView(
      key: const ValueKey('parent-growth-activity'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        const Text(
          'Growth & activity',
          style: TextStyle(
            color: _ink,
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Reading activity, practice, streaks, and child-created notes.',
          style: TextStyle(color: _muted),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.local_fire_department_rounded,
                value: '$streak',
                label: 'Day streak',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.insights_rounded,
                value: '${overview.growthActivities.length}',
                label: 'Activities',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Recent activity',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        if (overview.growthActivities.isEmpty)
          const _EmptyCard('No activity yet.')
        else
          ...overview.growthActivities
              .take(6)
              .map(
                (item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFEAE3FF),
                    child: Icon(
                      _string(item['type']) == 'practice'
                          ? Icons.psychology_rounded
                          : Icons.menu_book_rounded,
                      color: _purple,
                    ),
                  ),
                  title: Text(
                    _string(item['type']) == 'practice'
                        ? 'Completed an exercise'
                        : 'Read a story',
                  ),
                  subtitle: Text(
                    _string(item['localDateKey']).isEmpty
                        ? 'Recently'
                        : _string(item['localDateKey']),
                  ),
                ),
              ),
        const SizedBox(height: 20),
        const Text(
          'Child-created notes',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        if (overview.reflections.isEmpty)
          const _EmptyCard('No reflection notes yet.')
        else
          ...overview.reflections.map(
            (item) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(
                  Icons.sticky_note_2_rounded,
                  color: _purple,
                ),
                title: Text(
                  _firstString(item, ['title', 'sourceLabel'], 'Reflection'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(_firstString(item, ['text'], 'No note text')),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _purple),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        Text(label, style: const TextStyle(color: _muted)),
      ],
    ),
  );
}

class _ChildSettingsTab extends ConsumerStatefulWidget {
  const _ChildSettingsTab({required this.childId, required this.profile});
  final String childId;
  final UserProfile profile;

  @override
  ConsumerState<_ChildSettingsTab> createState() => _ChildSettingsTabState();
}

class _ChildSettingsTabState extends ConsumerState<_ChildSettingsTab> {
  static const _genders = [
    'Male',
    'Female',
    'Others',
    'Would not like to share',
  ];
  late final TextEditingController _name;
  late final TextEditingController _hobbies;
  late final TextEditingController _goals;
  late DateTime _birthday;
  late String _gender;
  var _saving = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.profile.name);
    _hobbies = TextEditingController(text: widget.profile.hobbies.join(', '));
    _goals = TextEditingController(
      text: widget.profile.readingGoals.join(', '),
    );
    _birthday =
        widget.profile.birthday ??
        DateTime(DateTime.now().year - (widget.profile.age ?? 8));
    _gender = _genders.contains(widget.profile.gender)
        ? widget.profile.gender!
        : _genders.last;
  }

  @override
  void dispose() {
    _name.dispose();
    _hobbies.dispose();
    _goals.dispose();
    super.dispose();
  }

  List<String> _list(TextEditingController controller) => controller.text
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .toList(growable: false);

  Future<void> _chooseBirthday() async {
    final now = DateTime.now();
    final value = await showDatePicker(
      context: context,
      initialDate: _birthday,
      firstDate: DateTime(now.year - 100),
      lastDate: now,
    );
    if (value != null) setState(() => _birthday = value);
  }

  Future<void> _save() async {
    if (_saving || _name.text.trim().isEmpty) return;
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await ref
          .read(userProfileRepositoryProvider)
          .updateLinkedProfile(
            profileId: widget.childId,
            name: _name.text,
            birthday: _birthday,
            gender: _gender,
            readingGoals: _list(_goals),
            hobbies: _list(_hobbies),
          );
      if (mounted) setState(() => _message = 'Settings saved.');
    } catch (_) {
      if (mounted) setState(() => _message = 'Could not save these settings.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    key: const ValueKey('parent-child-settings'),
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
    children: [
      const Text(
        'Child settings',
        style: TextStyle(
          color: _ink,
          fontSize: 25,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Update approved profile details, interests, and reading goals.',
        style: TextStyle(color: _muted),
      ),
      const SizedBox(height: 18),
      TextField(
        controller: _name,
        decoration: const InputDecoration(labelText: 'Name'),
      ),
      const SizedBox(height: 12),
      ListTile(
        tileColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Birthday'),
        subtitle: Text('${_birthday.month}/${_birthday.day}/${_birthday.year}'),
        onTap: _chooseBirthday,
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: _gender,
        decoration: const InputDecoration(labelText: 'Gender'),
        items: _genders
            .map((value) => DropdownMenuItem(value: value, child: Text(value)))
            .toList(growable: false),
        onChanged: (value) => setState(() => _gender = value ?? _gender),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _hobbies,
        decoration: const InputDecoration(
          labelText: 'Hobbies',
          helperText: 'Separate items with commas',
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _goals,
        decoration: const InputDecoration(
          labelText: 'Reading goals',
          helperText: 'Separate items with commas',
        ),
      ),
      if (_message != null) ...[
        const SizedBox(height: 12),
        Text(_message!, key: const ValueKey('linked-profile-save-message')),
      ],
      const SizedBox(height: 18),
      FilledButton(
        key: const ValueKey('save-linked-profile-settings'),
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving…' : 'Save settings'),
      ),
    ],
  );
}

class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF0C9),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const Icon(Icons.lock_outline_rounded, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(message)),
      ],
    ),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(message, style: const TextStyle(color: _muted)),
  );
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Center(child: Text(message));
}

class _RecentStory {
  const _RecentStory({
    required this.story,
    required this.progress,
    required this.practice,
  });

  final Story story;
  final Map<String, dynamic> progress;
  final Map<String, dynamic>? practice;
}

Map<String, Story> _storyCatalog(LinkedAccountOverview overview) {
  final result = <String, Story>{};
  for (final document in [
    ...overview.sharedStories,
    ...overview.personalizedStories,
  ]) {
    try {
      final story = Story.fromMap(document);
      result[story.id] = story;
    } on FormatException {
      // Omit malformed legacy stories from the parent-facing list.
    }
  }
  return result;
}

String _relativeTime(Map<String, dynamic> item) {
  DateTime? date;
  for (final key in ['updatedAt', 'completedAt', 'createdAt']) {
    final value = item[key];
    if (value is Timestamp) date = value.toDate();
    if (value is DateTime) date = value;
    if (date != null) break;
  }
  if (date == null) return 'Recently';
  final difference = DateTime.now().difference(date);
  if (difference.inDays == 0) return 'Today';
  if (difference.inDays == 1) return 'Yesterday';
  return '${difference.inDays} days ago';
}

int _activityStreak(List<Map<String, dynamic>> activity) {
  final days = activity
      .map((item) => DateTime.tryParse(_string(item['localDateKey'])))
      .whereType<DateTime>()
      .map((date) => DateTime(date.year, date.month, date.day))
      .toSet();
  if (days.isEmpty) return 0;
  final now = DateTime.now();
  var cursor = DateTime(now.year, now.month, now.day);
  if (!days.contains(cursor)) cursor = cursor.subtract(const Duration(days: 1));
  var streak = 0;
  while (days.contains(cursor)) {
    streak += 1;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

String _choiceLabel(FeelingQuestion question, String? optionId) {
  if (optionId == null || optionId.isEmpty) return 'No choice recorded';
  for (final option in question.options) {
    if (option.id == optionId) return '${option.emoji} ${option.label}';
  }
  return optionId;
}

String _firstString(
  Map<String, dynamic> item,
  List<String> keys,
  String fallback,
) {
  for (final key in keys) {
    final value = _string(item[key]);
    if (value.isNotEmpty) return value;
  }
  return fallback;
}

String _string(Object? value) => value is String ? value.trim() : '';

int _int(Object? value) => value is int ? value : 0;

Set<String> _stringSet(Object? value) =>
    value is Iterable ? value.map((item) => item.toString()).toSet() : const {};

Map<String, String> _stringMap(Object? value) => value is Map
    ? value.map((key, item) => MapEntry(key.toString(), item.toString()))
    : const {};

Map<String, int> _intMap(Object? value) => value is Map
    ? value.map((key, item) => MapEntry(key.toString(), item is int ? item : 0))
    : const {};

Map<String, List<String>> _stringListMap(Object? value) => value is Map
    ? value.map(
        (key, item) => MapEntry(
          key.toString(),
          item is Iterable
              ? item.map((choice) => choice.toString()).toList()
              : <String>[],
        ),
      )
    : const {};
