import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/habit_model.dart';
import '../../providers/habit_provider.dart';

/// Overall stats computed from existing habit data only.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsListProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final stats = _StatsData.from(habits, DateTime.now());

    final String subtitle;
    if (stats.bestStreak == 0) {
      subtitle = 'Check in to start a streak';
    } else if (stats.currentStreak >= stats.bestStreak) {
      subtitle = 'This is your best streak';
    } else {
      final gap = stats.bestStreak - stats.currentStreak;
      subtitle =
          'You\'re $gap ${gap == 1 ? 'day' : 'days'} from your best (${stats.bestStreak})';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const SizedBox(height: 8),
          Center(
            child: Text(
              '${stats.currentStreak}',
              style: theme.textTheme.displayLarge?.copyWith(
                fontSize: 72,
                height: 1.05,
                fontWeight: FontWeight.w800,
                color: cs.primary,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('day streak', style: theme.textTheme.titleMedium),
              const SizedBox(width: 4),
              Icon(
                Icons.local_fire_department_rounded,
                size: 18,
                color: cs.onSurface,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          Semantics(
            label: 'Completion over the last 4 weeks',
            child: Column(
              children: [
                for (final week in stats.weeks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        for (var i = 0; i < week.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: _cellColor(cs, week[i]),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Center(child: Text('Last 4 weeks', style: theme.textTheme.bodySmall)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  value: stats.completionPercent == null
                      ? '–'
                      : '${stats.completionPercent}%',
                  label: 'Completion',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  value: '${stats.bestStreak}',
                  label: 'Best streak',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  value: '${stats.totalCheckIns}',
                  label: 'Check-ins',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Color _cellColor(ColorScheme cs, _Cell cell) {
    if (cell.future || cell.fraction == null || cell.fraction == 0) {
      return cs.surfaceContainerHighest.withValues(
        alpha: cell.future ? 0.5 : 1,
      );
    }
    final f = cell.fraction!;
    if (f >= 1) return cs.primary;
    if (f >= 0.5) return cs.primary.withValues(alpha: 0.65);
    return cs.primary.withValues(alpha: 0.35);
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell {
  const _Cell({required this.fraction, required this.future});

  /// Share of planned habits checked in that day, or null if none planned.
  final double? fraction;
  final bool future;
}

class _StatsData {
  _StatsData({
    required this.currentStreak,
    required this.bestStreak,
    required this.totalCheckIns,
    required this.completionPercent,
    required this.weeks,
  });

  final int currentStreak;
  final int bestStreak;
  final int totalCheckIns;
  final int? completionPercent;
  final List<List<_Cell>> weeks;

  factory _StatsData.from(List<Habit> habits, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);

    var current = 0;
    var best = 0;
    var total = 0;
    for (final habit in habits) {
      habit.calculateCurrentStreak();
      if (habit.currentStreak > current) current = habit.currentStreak;
      if (habit.longestStreak > best) best = habit.longestStreak;
      total += habit.completedDays.length;
    }
    if (current > best) best = current;

    // Four calendar weeks (Mon-Sun) ending with the current week.
    final thisMonday = today.subtract(Duration(days: today.weekday - 1));
    final start = thisMonday.subtract(const Duration(days: 21));

    var planned = 0;
    var done = 0;
    final weeks = <List<_Cell>>[];
    for (var w = 0; w < 4; w++) {
      final row = <_Cell>[];
      for (var d = 0; d < 7; d++) {
        final date = DateTime(start.year, start.month, start.day + w * 7 + d);
        if (date.isAfter(today)) {
          row.add(const _Cell(fraction: null, future: true));
          continue;
        }
        var dayPlanned = 0;
        var dayDone = 0;
        for (final habit in habits) {
          final created = DateTime(
            habit.createdAt.year,
            habit.createdAt.month,
            habit.createdAt.day,
          );
          final checked = habit.isCompletedOn(date);
          if (!checked && (date.isBefore(created) || !habit.isScheduledOn(date))) {
            continue;
          }
          dayPlanned++;
          if (checked) dayDone++;
        }
        planned += dayPlanned;
        done += dayDone;
        row.add(
          _Cell(
            fraction: dayPlanned == 0 ? null : dayDone / dayPlanned,
            future: false,
          ),
        );
      }
      weeks.add(row);
    }

    return _StatsData(
      currentStreak: current,
      bestStreak: best,
      totalCheckIns: total,
      completionPercent: planned == 0 ? null : (done * 100 / planned).round(),
      weeks: weeks,
    );
  }
}
