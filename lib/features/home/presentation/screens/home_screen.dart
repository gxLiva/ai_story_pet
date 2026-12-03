import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_router.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../profile/providers/profile_data_providers.dart';
import '../../../stories/models/story.dart';
import '../../../stories/providers/story_providers.dart';
import '../../../stories/repository/story_repository.dart';
import '../../../stories/presentation/widgets/story_image.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    this.onStartStory,
    this.onCreatePersonalizedStory,
  });

  final VoidCallback? onStartStory;
  final VoidCallback? onCreatePersonalizedStory;

  static const Color _background = Color(0xFFF9F5FF);
  static const Color _ink = Color(0xFF111626);
  static const Color _muted = Color(0xFF707487);
  static const Color _purple = Color(0xFF7561E8);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityState = ref.watch(storyActivityProvider);
    final activity = activityState.asData?.value ?? const StoryActivity([]);
    final keepReadingStoryId = activity.mostRecentStoryId ?? miaStoryId;
    final story = ref.watch(storyProvider(keepReadingStoryId)).asData?.value;
    final readingKey = ref.watch(storyReadingKeyProvider(keepReadingStoryId));
    final readingState = ref.watch(storyReadingProvider(readingKey));
    final savedReadingState = activity.progressFor(keepReadingStoryId)?.state;
    final effectiveReadingState = savedReadingState ?? readingState;
    final sharedStoriesState = ref.watch(sharedStoriesProvider);
    final completedStoryIds = activity.completedStoryIds;
    final publicStories = [...?sharedStoriesState.asData?.value]
      ..sort((first, second) => first.id.compareTo(second.id));
    final shouldRecommendMia = !completedStoryIds.contains(miaStoryId);
    final recommendedStory = shouldRecommendMia
        ? ref.watch(storyProvider(miaStoryId)).asData?.value
        : publicStories.cast<Story?>().firstWhere(
            (candidate) =>
                candidate != null && !completedStoryIds.contains(candidate.id),
            orElse: () => publicStories.firstOrNull,
          );
    final recommendationIsLoading =
        !shouldRecommendMia && sharedStoriesState.isLoading;
    final personalizedStoryState = ref.watch(latestPersonalizedStoryProvider);
    final creationState = ref.watch(personalizedStoryCreationProvider);
    final pageCount = story?.pages.length ?? 1;
    final currentPage =
        effectiveReadingState.currentPageIndex.clamp(0, pageCount - 1) + 1;
    final progress = currentPage / pageCount;

    void openStory(String storyId) {
      if (onStartStory != null) {
        onStartStory!();
      } else {
        context.push(AppRoutes.storyPath(storyId));
      }
    }

    void createPersonalizedStory() {
      if (onCreatePersonalizedStory != null) {
        onCreatePersonalizedStory!();
      } else {
        ref.read(personalizedStoryCreationProvider.notifier).create();
      }
    }

    void retryLatestStory() {
      ref.invalidate(latestPersonalizedStoryIdProvider);
      ref.invalidate(latestPersonalizedStoryProvider);
    }

    Widget personalizedStorySection() {
      final personalizedStory = personalizedStoryState.asData?.value;
      return Column(
        children: [
          _PersonalizedStoryCard(
            onTap: creationState.isLoading ? null : createPersonalizedStory,
            isLoading: creationState.isLoading,
          ),
          if (creationState.isLoading) ...[
            const SizedBox(height: 12),
            const _PersonalizedStoryLoadingCard(),
          ],
          if (creationState.hasError) ...[
            const SizedBox(height: 12),
            _PersonalizedStoryErrorCard(onRetry: createPersonalizedStory),
          ],
          if (personalizedStoryState.isLoading && !creationState.isLoading) ...[
            const SizedBox(height: 12),
            const _PersonalizedStoryLoadingCard(
              message: 'Finding your latest story…',
            ),
          ],
          if (personalizedStoryState.hasError) ...[
            const SizedBox(height: 12),
            _PersonalizedStoryErrorCard(
              message: 'We could not load your latest story.',
              onRetry: retryLatestStory,
            ),
          ],
          if (personalizedStoryState.hasValue &&
              personalizedStory == null &&
              !creationState.isLoading &&
              !creationState.hasError) ...[
            const SizedBox(height: 12),
            const _PersonalizedStoryEmptyCard(),
          ],
          if (personalizedStory != null) ...[
            const SizedBox(height: 12),
            Opacity(
              opacity: creationState.isLoading ? 0.55 : 1,
              child: _PersonalizedStoryPreviewCard(
                story: personalizedStory,
                onTap: () =>
                    context.push(AppRoutes.storyPath(personalizedStory.id)),
              ),
            ),
          ],
        ],
      );
    }

    return ColoredBox(
      color: _background,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _HomeHeader(),
              const SizedBox(height: 22),
              _LumiStoryCard(
                story: recommendedStory,
                isLoading: recommendationIsLoading,
                hasError: !shouldRecommendMia && sharedStoriesState.hasError,
                onStartStory: recommendedStory == null
                    ? null
                    : () => openStory(recommendedStory.id),
              ),
              const SizedBox(height: 20),
              const Row(
                children: [
                  Expanded(
                    child: _ProgressCard(
                      backgroundColor: Color(0xFFFFD37D),
                      emoji: '🔥',
                      label: 'DAYS',
                      value: '12',
                      valueColor: Color(0xFF3D2900),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _ProgressCard(
                      backgroundColor: Colors.white,
                      emoji: '💖',
                      label: 'FEELINGS',
                      value: '86%',
                      valueColor: _ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              const Text(
                'Keep reading 📖',
                style: TextStyle(
                  color: _ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 14),
              _ReadingCard(
                story: story,
                currentPage: currentPage,
                pageCount: pageCount,
                progress: progress,
                onTap: () => openStory(keepReadingStoryId),
              ),
              const SizedBox(height: 30),
              const Text(
                'Made just for you ✨',
                style: TextStyle(
                  color: _ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 14),
              personalizedStorySection(),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonalizedStoryPreviewCard extends StatelessWidget {
  const _PersonalizedStoryPreviewCard({
    required this.story,
    required this.onTap,
  });

  final Story story;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final description = story.description.isNotEmpty
        ? story.description
        : story.pages.first.text;
    final readingTime = story.readingTimeMinutes > 0
        ? story.readingTimeMinutes
        : 1;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('personalized-story-preview'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: StoryImage(
                  path: story.coverImagePath,
                  width: 92,
                  height: 112,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      story.category.toUpperCase(),
                      style: const TextStyle(
                        color: HomeScreen._purple,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      story.title,
                      style: const TextStyle(
                        color: HomeScreen._ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: HomeScreen._muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '${story.pages.length} pages • $readingTime min read',
                      style: const TextStyle(
                        color: HomeScreen._muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        Text(
                          'Read my story',
                          style: TextStyle(
                            color: HomeScreen._purple,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(width: 5),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: HomeScreen._purple,
                          size: 18,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonalizedStoryLoadingCard extends StatelessWidget {
  const _PersonalizedStoryLoadingCard({this.message = 'Creating your story…'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('personalized-story-loading'),
      height: 150,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(color: HomeScreen._purple),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            style: const TextStyle(
              color: HomeScreen._ink,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonalizedStoryEmptyCard extends StatelessWidget {
  const _PersonalizedStoryEmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('personalized-story-empty'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              child: Image(
                image: AssetImage('assets/images/lumi_fox.png'),
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),
          SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No stories yet',
                  style: TextStyle(
                    color: HomeScreen._ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Create your first story with Lumie!',
                  style: TextStyle(
                    color: HomeScreen._muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonalizedStoryErrorCard extends StatelessWidget {
  const _PersonalizedStoryErrorCard({
    this.message = 'We could not create your story. Please try again.',
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('personalized-story-error'),
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: HomeScreen._ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const ValueKey('retry-personalized-story-button'),
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _PersonalizedStoryCard extends StatelessWidget {
  const _PersonalizedStoryCard({required this.onTap, required this.isLoading});

  final VoidCallback? onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        key: const ValueKey('personalized-story-card'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFE6A8), Color(0xFFFFCDAE)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1848347A),
              blurRadius: 22,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -34,
              right: -24,
              child: _DecorativeCircle(size: 118, color: Color(0x42FFFFFF)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your next adventure',
                          style: TextStyle(
                            color: Color(0xFF4B2F28),
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'A brand-new story inspired by what you love.',
                          style: TextStyle(
                            color: Color(0xFF77534A),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: const ValueKey(
                              'create-personalized-story-button',
                            ),
                            onTap: onTap,
                            borderRadius: BorderRadius.circular(18),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isLoading)
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFF7561E8),
                                        ),
                                      )
                                    else
                                      const Icon(
                                        Icons.auto_awesome_rounded,
                                        color: Color(0xFF7561E8),
                                        size: 18,
                                      ),
                                    const SizedBox(width: 7),
                                    Text(
                                      isLoading
                                          ? 'Creating my story…'
                                          : 'Create a new story',
                                      style: const TextStyle(
                                        color: Color(0xFF5B4CDD),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 92,
                    height: 118,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: const Image(
                      image: AssetImage('assets/images/lumi_fox.png'),
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends ConsumerStatefulWidget {
  const _HomeHeader();

  @override
  ConsumerState<_HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends ConsumerState<_HomeHeader> {
  bool _isLoggingOut = false;

  String _userName() {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final displayName = profile?.name.trim();

    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }

    return 'Reader';
  }

  Future<void> _logOut() async {
    if (_isLoggingOut) {
      return;
    }

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await ref.read(authRepositoryProvider).logOut();
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to log out. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = _userName();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hi there,',
              style: TextStyle(
                color: HomeScreen._muted,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '$userName 👋',
              style: const TextStyle(
                color: HomeScreen._ink,
                fontSize: 27,
                fontWeight: FontWeight.w800,
                height: 1.08,
              ),
            ),
          ],
        ),
        Material(
          color: const Color(0xFFF2E4FA),
          shape: const CircleBorder(),
          child: IconButton(
            onPressed: _isLoggingOut ? null : _logOut,
            tooltip: 'Log out',
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: HomeScreen._purple,
                    ),
                  )
                : const Icon(
                    Icons.logout_rounded,
                    color: HomeScreen._purple,
                    size: 22,
                  ),
          ),
        ),
      ],
    );
  }
}

class _LumiStoryCard extends StatelessWidget {
  const _LumiStoryCard({
    required this.story,
    required this.isLoading,
    required this.hasError,
    this.onStartStory,
  });

  final Story? story;
  final bool isLoading;
  final bool hasError;
  final VoidCallback? onStartStory;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 258,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF917EFF), Color(0xFF5C50DA)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: -58,
            right: -50,
            child: _DecorativeCircle(size: 170, color: Color(0x299E96EE)),
          ),
          const Positioned(
            left: -42,
            bottom: -74,
            child: _DecorativeCircle(size: 132, color: Color(0x409FD9B0)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF9E9),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: const Image(
                            image: AssetImage('assets/images/lumi_fox.png'),
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                          ),
                        ),
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Container(
                            width: 19,
                            height: 19,
                            decoration: BoxDecoration(
                              color: const Color(0xFF59E8A8),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lumi 🦊',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Ready to play!',
                            style: TextStyle(
                              color: Color(0xFFF2EFFF),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  height: 61,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    color: const Color(0x299999EE),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      isLoading
                          ? 'Finding your next story…'
                          : hasError
                          ? 'Your next story is taking a little longer.'
                          : 'Next up: ${story?.title ?? 'Mia Joins the Game'} 📚',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    key: const ValueKey('start-recommended-story-button'),
                    onPressed: onStartStory,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      foregroundColor: const Color(0xFF5B4CDD),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    icon: const Icon(Icons.menu_book_rounded, size: 22),
                    label: const Text('Start'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.backgroundColor,
    required this.emoji,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final Color backgroundColor;
  final String emoji;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 112,
      padding: const EdgeInsets.fromLTRB(17, 16, 15, 13),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: backgroundColor == Colors.white
            ? const [
                BoxShadow(
                  color: Color(0x0D48347A),
                  blurRadius: 22,
                  offset: Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 25)),
              const Spacer(),
              Text(
                label,
                style: TextStyle(
                  color: valueColor.withValues(alpha: 0.62),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 35,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadingCard extends StatelessWidget {
  const _ReadingCard({
    required this.story,
    required this.currentPage,
    required this.pageCount,
    required this.progress,
    required this.onTap,
  });

  final Story? story;
  final int currentPage;
  final int pageCount;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayStory = story;
    final title = displayStory?.title ?? 'Mia Joins the Game';
    final imagePath =
        displayStory?.coverImagePath ?? 'assets/images/mia_joins_game.png';
    final category = displayStory?.category ?? 'Friendship';
    return Semantics(
      key: const ValueKey('keep-reading-story-card'),
      button: true,
      label: 'Continue $title',
      child: GestureDetector(
        key: ValueKey(
          displayStory?.id == null || displayStory?.id == miaStoryId
              ? 'mia-story-card'
              : 'recent-story-card',
        ),
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D48347A),
                blurRadius: 22,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              SizedBox(
                height: 146,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoryImage(path: imagePath, fit: BoxFit.cover),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xB53A2D8E)],
                          stops: [0.48, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircleAvatar(
                              radius: 3,
                              backgroundColor: Color(0xFFFF826B),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              category.toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFF343746),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 13,
                      right: 13,
                      bottom: 12,
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          '$currentPage / $pageCount pages',
                          style: const TextStyle(
                            color: HomeScreen._muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${(progress * 100).round()}%',
                          style: const TextStyle(
                            color: HomeScreen._purple,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: const Color(0xFFE9E3F8),
                        valueColor: const AlwaysStoppedAnimation(
                          HomeScreen._purple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
