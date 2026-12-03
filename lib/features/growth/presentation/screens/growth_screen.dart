import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/growth_data.dart';
import '../../models/reflection_note.dart';
import '../../providers/growth_providers.dart';

const _background = Color(0xFFF9F5FF);
const _ink = Color(0xFF171B2C);
const _muted = Color(0xFF72768A);
const _purple = Color(0xFF7561E8);
const _orange = Color(0xFFFF9B61);

class GrowthScreen extends ConsumerStatefulWidget {
  const GrowthScreen({super.key, this.now});

  final DateTime? now;

  @override
  ConsumerState<GrowthScreen> createState() => _GrowthScreenState();
}

class _GrowthScreenState extends ConsumerState<GrowthScreen> {
  late DateTime _visibleMonth;

  DateTime get _currentDate => widget.now ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    final current = _currentDate;
    _visibleMonth = DateTime(current.year, current.month);
  }

  void _changeMonth(int offset) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + offset,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(growthDashboardProvider);
    final reflections = ref.watch(growthReflectionsProvider);
    final recentStories = ref.watch(recentReadStoryOptionsProvider);
    final currentDate = _currentDate;

    return ColoredBox(
      color: _background,
      child: SafeArea(
        bottom: false,
        child: dashboard.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _GrowthError(
            onRetry: () {
              ref.invalidate(growthStoryCompletionsProvider);
              ref.invalidate(growthPracticeCompletionsProvider);
              ref.invalidate(growthActivitiesProvider);
            },
          ),
          data: (data) => SingleChildScrollView(
            key: const ValueKey('growth-screen'),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Growth',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 31,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your reading and practice this month',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
                _MonthlyHeatMap(
                  data: data,
                  month: _visibleMonth,
                  onPreviousMonth: () => _changeMonth(-1),
                  onNextMonth: () => _changeMonth(1),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        key: const ValueKey('stories-completed-card'),
                        icon: Icons.auto_stories_rounded,
                        iconColor: _orange,
                        value: '${data.completedStories}',
                        label: 'Stories',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        key: const ValueKey('practices-completed-card'),
                        icon: Icons.extension_rounded,
                        iconColor: _purple,
                        value: '${data.completedPractices}',
                        label: 'Practices',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        key: const ValueKey('current-streak-card'),
                        icon: Icons.local_fire_department_rounded,
                        iconColor: const Color(0xFFFFC657),
                        value: '${data.currentStreak(currentDate)}d',
                        label: 'Streak',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                _ReflectionsSection(
                  reflections: reflections,
                  recentStories: recentStories,
                  onAdd: () => _showAddReflection(context, recentStories),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAddReflection(
    BuildContext context,
    List<ReflectionStoryOption> recentStories,
  ) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color(0x990F0B19),
      builder: (context) => _AddReflectionDialog(recentStories: recentStories),
    );
  }
}

class _MonthlyHeatMap extends StatelessWidget {
  const _MonthlyHeatMap({
    required this.data,
    required this.month,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  final GrowthDashboardData data;
  final DateTime month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final days = data.monthlyActivity(month);
    final leadingSpaces = DateTime(month.year, month.month).weekday - 1;
    final cellCount = ((leadingSpaces + days.length) / 7).ceil() * 7;

    return Container(
      key: const ValueKey('growth-activity-heatmap'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: const Color(0xFF29233F),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x38211A39),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_monthName(month.month)} ${month.year}',
                  key: const ValueKey('growth-heatmap-month'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              _MonthButton(
                key: const ValueKey('growth-previous-month'),
                tooltip: 'Previous month',
                icon: Icons.chevron_left_rounded,
                onPressed: onPreviousMonth,
              ),
              const SizedBox(width: 6),
              _MonthButton(
                key: const ValueKey('growth-next-month'),
                tooltip: 'Next month',
                icon: Icons.chevron_right_rounded,
                onPressed: onNextMonth,
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Daily activity',
            style: TextStyle(
              color: Color(0xFFC7BEDD),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 7.0;
              final cellSize = math.min(
                38.0,
                (constraints.maxWidth - spacing * 6) / 7,
              );
              final gridWidth = cellSize * 7 + spacing * 6;
              final rowCount = cellCount ~/ 7;
              return SizedBox(
                width: gridWidth,
                child: Column(
                  children: [
                    _WeekdayHeader(cellSize: cellSize, spacing: spacing),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: rowCount * cellSize + (rowCount - 1) * spacing,
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              crossAxisSpacing: spacing,
                              mainAxisSpacing: spacing,
                            ),
                        itemCount: cellCount,
                        itemBuilder: (context, index) {
                          final dayIndex = index - leadingSpaces;
                          if (dayIndex < 0 || dayIndex >= days.length) {
                            return const SizedBox.shrink();
                          }
                          return _HeatMapDay(day: days[dayIndex]);
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          const _HeatMapLegend(),
        ],
      ),
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader({required this.cellSize, required this.spacing});

  final double cellSize;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < 7; index++) ...[
          SizedBox(
            width: cellSize,
            child: Text(
              const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][index],
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFBDB3D5),
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (index < 6) SizedBox(width: spacing),
        ],
      ],
    );
  }
}

class _MonthButton extends StatelessWidget {
  const _MonthButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xFF443C5B),
        minimumSize: const Size(34, 34),
      ),
      icon: Icon(icon, size: 21),
    );
  }
}

class _HeatMapDay extends StatelessWidget {
  const _HeatMapDay({required this.day});

  final GrowthDayActivity day;

  @override
  Widget build(BuildContext context) {
    final message = _activityTooltip(day);
    final square = Semantics(
      label: day.total == 0
          ? '${_monthName(day.date.month)} ${day.date.day}, ${day.date.year}: no activity'
          : message,
      button: true,
      child: Material(
        color: _activityColor(day.total),
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          key: ValueKey('growth-day-${_dateKey(day.date)}'),
          borderRadius: BorderRadius.circular(7),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.hovered)
                ? Colors.transparent
                : null;
          }),
          onTap: () => _showDayDetails(context, day),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: day.total == 0
                  ? Border.all(color: const Color(0xFF5C5373))
                  : null,
            ),
            child: Center(
              child: Text(
                '${day.date.day}',
                style: TextStyle(
                  color: day.total == 0
                      ? const Color(0xFFC7BEDD)
                      : const Color(0xFF4B2530),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (day.total == 0) return square;
    return Tooltip(
      message: message,
      waitDuration: const Duration(milliseconds: 300),
      triggerMode: TooltipTriggerMode.longPress,
      child: square,
    );
  }
}

Future<void> _showDayDetails(BuildContext context, GrowthDayActivity day) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) => _DayDetailsSheet(day: day),
  );
}

class _DayDetailsSheet extends StatelessWidget {
  const _DayDetailsSheet({required this.day});

  final GrowthDayActivity day;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        key: const ValueKey('growth-day-details'),
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              child: Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9D2E5),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '${_monthName(day.date.month)} ${day.date.day}, ${day.date.year}',
              key: const ValueKey('growth-day-details-date'),
              style: const TextStyle(
                color: _ink,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              day.total == 0
                  ? 'No activity recorded'
                  : '${day.total} ${day.total == 1 ? 'activity' : 'activities'} recorded',
              key: const ValueKey('growth-day-details-total'),
              style: const TextStyle(
                color: _muted,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _DayStat(
                    key: const ValueKey('growth-day-details-stories'),
                    icon: Icons.auto_stories_rounded,
                    iconColor: _orange,
                    value: day.stories,
                    label: day.stories == 1 ? 'Story' : 'Stories',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DayStat(
                    key: const ValueKey('growth-day-details-practices'),
                    icon: Icons.extension_rounded,
                    iconColor: _purple,
                    value: day.practices,
                    label: day.practices == 1 ? 'Practice' : 'Practices',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayStat extends StatelessWidget {
  const _DayStat({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F3FC),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 23),
          const SizedBox(height: 13),
          Text(
            '$value',
            style: const TextStyle(
              color: _ink,
              fontSize: 27,
              height: 1,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeatMapLegend extends StatelessWidget {
  const _HeatMapLegend();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const Text(
          'Less',
          style: TextStyle(
            color: Color(0xFFBDB3D5),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 7),
        for (var level = 0; level < 5; level++) ...[
          Container(
            width: 15,
            height: 15,
            decoration: BoxDecoration(
              color: _activityColor(level),
              borderRadius: BorderRadius.circular(4),
              border: level == 0
                  ? Border.all(color: const Color(0xFF5C5373))
                  : null,
            ),
          ),
          const SizedBox(width: 4),
        ],
        const SizedBox(width: 3),
        const Text(
          'More',
          style: TextStyle(
            color: Color(0xFFBDB3D5),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 132),
      padding: const EdgeInsets.fromLTRB(15, 17, 10, 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D523B7C),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(height: 20),
          Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 28,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class AllReflectionsScreen extends ConsumerWidget {
  const AllReflectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reflections = ref.watch(growthReflectionsProvider);
    final recentStories = ref.watch(recentReadStoryOptionsProvider);

    return ColoredBox(
      color: _background,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          key: const ValueKey('all-reflections-screen'),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                key: const ValueKey('all-reflections-back-button'),
                tooltip: 'Back to Growth',
                onPressed: () => context.pop(),
                style: IconButton.styleFrom(
                  foregroundColor: _ink,
                  backgroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(height: 18),
              const Text(
                'All reflections',
                style: TextStyle(
                  color: _ink,
                  fontSize: 31,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Every note from your reading journey',
                style: TextStyle(
                  color: _muted,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 22),
              reflections.when(
                loading: () => const _ReflectionLoading(),
                error: (_, _) => _ReflectionError(
                  onRetry: () => ref.invalidate(growthReflectionsProvider),
                ),
                data: (notes) => notes.isEmpty
                    ? const _EmptyReflections()
                    : _ReflectionBoard(
                        notes: notes,
                        recentStories: recentStories,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReflectionsSection extends ConsumerWidget {
  const _ReflectionsSection({
    required this.reflections,
    required this.recentStories,
    required this.onAdd,
  });

  final AsyncValue<List<ReflectionNote>> reflections;
  final List<ReflectionStoryOption> recentStories;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My reflections',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Keep the things you learned close.',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              key: const ValueKey('add-reflection-button'),
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: _purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                'Add note',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        reflections.when(
          loading: () => const _ReflectionLoading(),
          error: (_, _) => _ReflectionError(
            onRetry: () => ref.invalidate(growthReflectionsProvider),
          ),
          data: (notes) {
            if (notes.isEmpty) return const _EmptyReflections();
            final recentNotes = notes.take(4).toList(growable: false);
            return Column(
              children: [
                _ReflectionBoard(
                  notes: recentNotes,
                  recentStories: recentStories,
                ),
                if (notes.length > 4) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    key: const ValueKey('show-all-reflections-button'),
                    onPressed: () => context.push('/growth/reflections'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _purple,
                      side: const BorderSide(color: _purple),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 13,
                      ),
                    ),
                    icon: const Icon(Icons.grid_view_rounded, size: 18),
                    label: const Text(
                      'Show all notes',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ReflectionBoard extends ConsumerWidget {
  const _ReflectionBoard({required this.notes, required this.recentStories});

  final List<ReflectionNote> notes;
  final List<ReflectionStoryOption> recentStories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 3 : 2;
        return GridView.builder(
          key: const ValueKey('reflection-board'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: notes.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.82,
          ),
          itemBuilder: (context, index) => _ReflectionCard(
            note: notes[index],
            onEdit: () =>
                _showEditReflection(context, notes[index], recentStories),
            onDelete: () => _deleteReflection(context, ref, notes[index]),
          ),
        );
      },
    );
  }
}

Future<void> _showEditReflection(
  BuildContext context,
  ReflectionNote note,
  List<ReflectionStoryOption> recentStories,
) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0x990F0B19),
    builder: (context) =>
        _AddReflectionDialog(recentStories: recentStories, existingNote: note),
  );
}

Future<void> _deleteReflection(
  BuildContext context,
  WidgetRef ref,
  ReflectionNote note,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Remove this reflection?'),
      content: const Text('This note will be permanently removed.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep note'),
        ),
        FilledButton(
          key: const ValueKey('confirm-delete-reflection'),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Remove'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await ref.read(growthReflectionServiceProvider).delete(note.id);
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('We could not remove that note.')),
    );
  }
}

class _ReflectionCard extends StatelessWidget {
  const _ReflectionCard({
    required this.note,
    required this.onEdit,
    required this.onDelete,
  });

  final ReflectionNote note;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('reflection-note-${note.id}'),
      padding: const EdgeInsets.fromLTRB(15, 10, 9, 14),
      decoration: BoxDecoration(
        color: Color(note.colorValue),
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18513D24),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  note.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF3A3043),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                key: ValueKey('reflection-menu-${note.id}'),
                padding: EdgeInsets.zero,
                tooltip: 'Reflection options',
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: Color(0xFF564B5D),
                  size: 21,
                ),
                onSelected: (action) {
                  if (action == 'edit') {
                    onEdit();
                  } else {
                    onDelete();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit note')),
                  PopupMenuItem(value: 'delete', child: Text('Delete note')),
                ],
              ),
            ],
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.48),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  note.sourceType == ReflectionSourceType.story
                      ? 'STORY'
                      : 'TOPIC',
                  style: const TextStyle(
                    color: Color(0xFF5C5064),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  note.sourceLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xB35C5064),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Text(
              note.text,
              overflow: TextOverflow.fade,
              style: const TextStyle(
                color: Color(0xFF342B3B),
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _reflectionTime(note.createdAt),
            style: const TextStyle(
              color: Color(0xB35C5064),
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyReflections extends StatelessWidget {
  const _EmptyReflections();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('empty-reflections'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Column(
        children: [
          Icon(Icons.sticky_note_2_rounded, color: _orange, size: 34),
          SizedBox(height: 10),
          Text(
            'Your reflection board is ready',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Add a note about a story or topic that stayed with you.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReflectionLoading extends StatelessWidget {
  const _ReflectionLoading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 100,
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _ReflectionError extends StatelessWidget {
  const _ReflectionError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Text('We could not load your reflections.'),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class _AddReflectionDialog extends ConsumerStatefulWidget {
  const _AddReflectionDialog({required this.recentStories, this.existingNote});

  final List<ReflectionStoryOption> recentStories;
  final ReflectionNote? existingNote;

  @override
  ConsumerState<_AddReflectionDialog> createState() =>
      _AddReflectionDialogState();
}

class _AddReflectionDialogState extends ConsumerState<_AddReflectionDialog> {
  static const _existingStoryValue = '__existing_story__';
  static const _customTopicValue = '__custom_topic__';
  static const _colors = [0xFFFFE59B, 0xFFFFBE9F, 0xFFD4BEF7, 0xFFAEE2F3];
  static const _topics = [
    'Friendship',
    'Transition',
    'Big Feelings',
    'Courage',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _reflectionController;
  late final TextEditingController _customTopicController;
  ReflectionSourceType _sourceType = ReflectionSourceType.story;
  String? _sourceValue;
  String? _sourceLabel;
  int _colorValue = _colors.first;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.existingNote != null;
  bool get _usesExistingStoryOption {
    final note = widget.existingNote;
    return note?.sourceType == ReflectionSourceType.story &&
        !widget.recentStories.any((story) => story.title == note!.sourceLabel);
  }

  bool get _hasStoryOption =>
      widget.recentStories.isNotEmpty || _usesExistingStoryOption;
  @override
  void initState() {
    super.initState();
    final note = widget.existingNote;
    _titleController = TextEditingController(text: note?.title);
    _reflectionController = TextEditingController(text: note?.text);
    _customTopicController = TextEditingController();
    if (note == null) return;

    _sourceType = note.sourceType;
    _sourceLabel = note.sourceLabel;
    _colorValue = note.colorValue;
    if (note.sourceType == ReflectionSourceType.topic) {
      if (_topics.contains(note.sourceLabel)) {
        _sourceValue = note.sourceLabel;
      } else {
        _sourceValue = _customTopicValue;
        _customTopicController.text = note.sourceLabel;
      }
    } else {
      final matchingStories = widget.recentStories.where(
        (story) => story.title == note.sourceLabel,
      );
      _sourceValue = matchingStories.isEmpty
          ? _existingStoryValue
          : matchingStories.first.id;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _reflectionController.dispose();
    _customTopicController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final service = ref.read(growthReflectionServiceProvider);
      if (_isEditing) {
        await service.update(
          reflectionId: widget.existingNote!.id,
          title: _titleController.text,
          sourceType: _sourceType,
          sourceLabel: _sourceLabel!,
          text: _reflectionController.text,
          colorValue: _colorValue,
        );
      } else {
        await service.create(
          title: _titleController.text,
          sourceType: _sourceType,
          sourceLabel: _sourceLabel!,
          text: _reflectionController.text,
          colorValue: _colorValue,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = _isEditing
            ? 'We could not update your reflection. Please try again.'
            : 'We could not save your reflection. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.fromLTRB(20, 24, 20, 24 + keyboard * 0.3),
      child: AnimatedContainer(
        key: const ValueKey('reflection-sticky-editor'),
        duration: const Duration(milliseconds: 220),
        width: 420,
        constraints: const BoxConstraints(maxHeight: 620),
        decoration: BoxDecoration(
          color: Color(_colorValue),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 32,
              offset: Offset(0, 18),
            ),
          ],
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit reflection' : 'New reflection',
                        style: const TextStyle(
                          color: Color(0xFF3A3043),
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const Divider(color: Color(0x403A3043)),
                const SizedBox(height: 10),
                TextFormField(
                  key: const ValueKey('reflection-title-field'),
                  controller: _titleController,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Title',
                    hintText: 'Give your reflection a title',
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.52),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  style: const TextStyle(
                    color: Color(0xFF342B3B),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Add a title for your reflection.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('reflection-text-field'),
                  controller: _reflectionController,
                  minLines: 6,
                  maxLines: 9,
                  maxLength: 600,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Content',
                    hintText: 'Take a note…',
                    filled: true,
                    fillColor: Color(0x33FFFFFF),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  style: const TextStyle(
                    color: Color(0xFF342B3B),
                    fontSize: 16,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Write a few words about what you learned.'
                      : null,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Connect to',
                  style: TextStyle(
                    color: Color(0xFF3A3043),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<ReflectionSourceType>(
                  segments: const [
                    ButtonSegment(
                      value: ReflectionSourceType.story,
                      icon: Icon(Icons.auto_stories_rounded),
                      label: Text('Story'),
                    ),
                    ButtonSegment(
                      value: ReflectionSourceType.topic,
                      icon: Icon(Icons.lightbulb_rounded),
                      label: Text('Topic'),
                    ),
                  ],
                  selected: {_sourceType},
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    foregroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? Colors.white
                          : const Color(0xFF3A3043),
                    ),
                    backgroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? _noteAccent(_colorValue)
                          : Colors.white.withValues(alpha: 0.36),
                    ),
                    side: WidgetStatePropertyAll(
                      BorderSide(color: _noteAccent(_colorValue)),
                    ),
                  ),
                  onSelectionChanged: (selection) {
                    setState(() {
                      _sourceType = selection.first;
                      final note = widget.existingNote;
                      if (_sourceType == ReflectionSourceType.story &&
                          note?.sourceType == ReflectionSourceType.story) {
                        final matchingStories = widget.recentStories.where(
                          (story) => story.title == note!.sourceLabel,
                        );
                        _sourceValue = matchingStories.isEmpty
                            ? _existingStoryValue
                            : matchingStories.first.id;
                        _sourceLabel = note!.sourceLabel;
                      } else if (_sourceType == ReflectionSourceType.topic &&
                          note?.sourceType == ReflectionSourceType.topic) {
                        if (_topics.contains(note!.sourceLabel)) {
                          _sourceValue = note.sourceLabel;
                        } else {
                          _sourceValue = _customTopicValue;
                          _customTopicController.text = note.sourceLabel;
                        }
                        _sourceLabel = note.sourceLabel;
                      } else {
                        _sourceValue = null;
                        _sourceLabel = null;
                      }
                    });
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: const ValueKey('reflection-source-dropdown'),
                  initialValue: _sourceValue,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _sourceType == ReflectionSourceType.story
                        ? 'Story you read'
                        : 'Topic',
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.52),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  hint: Text(
                    _sourceType == ReflectionSourceType.story
                        ? !_hasStoryOption
                              ? 'Read a story to reflect on it'
                              : 'Choose a story'
                        : 'Choose a topic',
                  ),
                  items: _sourceType == ReflectionSourceType.story
                      ? [
                          if (_usesExistingStoryOption)
                            DropdownMenuItem(
                              value: _existingStoryValue,
                              child: Text(
                                widget.existingNote!.sourceLabel,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ...widget.recentStories.map(
                            (story) => DropdownMenuItem(
                              value: story.id,
                              child: Text(
                                story.title,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ]
                      : _topics
                            .map(
                              (topic) => DropdownMenuItem(
                                value: topic,
                                child: Text(topic),
                              ),
                            )
                            .followedBy(const [
                              DropdownMenuItem(
                                value: _customTopicValue,
                                child: Text('Custom topic…'),
                              ),
                            ])
                            .toList(growable: false),
                  onChanged:
                      _sourceType == ReflectionSourceType.story &&
                          !_hasStoryOption
                      ? null
                      : (value) {
                          setState(() {
                            _sourceValue = value;
                            if (value == _existingStoryValue) {
                              _sourceLabel = widget.existingNote!.sourceLabel;
                            } else if (value == _customTopicValue) {
                              _sourceLabel = _customTopicController.text.trim();
                            } else if (_sourceType ==
                                ReflectionSourceType.topic) {
                              _sourceLabel = value;
                            } else {
                              _sourceLabel = widget.recentStories
                                  .firstWhere((story) => story.id == value)
                                  .title;
                            }
                          });
                        },
                  validator: (value) => value == null
                      ? _sourceType == ReflectionSourceType.story &&
                                !_hasStoryOption
                            ? 'Read a story before adding a story reflection.'
                            : 'Choose one option.'
                      : null,
                ),
                if (_sourceType == ReflectionSourceType.topic &&
                    _sourceValue == _customTopicValue) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('reflection-custom-topic-field'),
                    controller: _customTopicController,
                    maxLength: 60,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Custom topic',
                      hintText: 'Type your own topic',
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.52),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (value) => _sourceLabel = value.trim(),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a topic.'
                        : null,
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    for (final color in _colors) ...[
                      InkWell(
                        key: ValueKey('reflection-color-$color'),
                        onTap: () => setState(() => _colorValue = color),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: 34,
                          height: 34,
                          margin: const EdgeInsets.only(right: 9),
                          decoration: BoxDecoration(
                            color: Color(color),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _colorValue == color
                                  ? const Color(0xFF3A3043)
                                  : const Color(0x553A3043),
                              width: _colorValue == color ? 2.5 : 1,
                            ),
                          ),
                          child: _colorValue == color
                              ? const Icon(Icons.check_rounded, size: 18)
                              : null,
                        ),
                      ),
                    ],
                    const Spacer(),
                    FilledButton(
                      key: const ValueKey('save-reflection-button'),
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF3A3043),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 13,
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isEditing ? 'Save' : 'Finish',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: Color(0xFF8C1D18),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GrowthError extends StatelessWidget {
  const _GrowthError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: _purple, size: 42),
            const SizedBox(height: 14),
            const Text(
              'We could not load your growth yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

String _monthName(int month) => const [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
][month - 1];

Color _activityColor(int total) => switch (total) {
  <= 0 => const Color(0xFF443C5B),
  1 => const Color(0xFFFFD2B8),
  2 => const Color(0xFFFFAD7D),
  3 => const Color(0xFFFF865F),
  _ => const Color(0xFFFF6245),
};

Color _noteAccent(int colorValue) {
  final hsl = HSLColor.fromColor(Color(colorValue));
  return hsl
      .withLightness((hsl.lightness - 0.38).clamp(0.18, 0.42))
      .withSaturation((hsl.saturation + 0.08).clamp(0.0, 1.0))
      .toColor();
}

String _activityTooltip(GrowthDayActivity day) {
  final stories = '${day.stories} ${day.stories == 1 ? 'story' : 'stories'}';
  final practices =
      '${day.practices} ${day.practices == 1 ? 'practice' : 'practices'}';
  return '${_monthName(day.date.month)} ${day.date.day}, ${day.date.year}\n'
      '$stories • $practices';
}

String _dateKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

String _reflectionTime(DateTime value) {
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour < 12 ? 'AM' : 'PM';
  return '${_monthName(value.month).substring(0, 3)} ${value.day}, '
      '${value.year} • $hour:$minute $period';
}
