import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/habit_model.dart';
import '../../providers/habit_provider.dart';
import '../../services/gamification_service.dart' as gamification;

/// Badge status and progress. Reads the existing unlock rules, changes none.
class BadgeStatus {
  const BadgeStatus({
    required this.badge,
    required this.unlocked,
    required this.current,
    required this.target,
    required this.unit,
  });

  final gamification.Badge badge;
  final bool unlocked;
  final int current;
  final int target;
  final String unit;

  /// For example "3 of 7 days".
  String get progressLabel =>
      '${current > target ? target : current} of $target $unit';
}

List<BadgeStatus> badgeStatuses(List<Habit> habits) {
  final unlockedIds = <String>{};
  for (final habit in habits) {
    unlockedIds.addAll(
      gamification.GamificationService.getUnlockedBadges(habit).map((b) => b.id),
    );
  }
  unlockedIds.addAll(
    gamification.GamificationService.getUnlockedBadgesOverall(
      habits,
      0,
    ).map((b) => b.id),
  );

  var bestStreak = 0;
  for (final habit in habits) {
    habit.calculateCurrentStreak();
    if (habit.currentStreak > bestStreak) bestStreak = habit.currentStreak;
  }
  final totalCheckIns = gamification.GamificationService.totalCheckIns(habits);

  return [
    for (final badge in gamification.GamificationService.allBadges)
      BadgeStatus(
        badge: badge,
        unlocked: unlockedIds.contains(badge.id),
        target: badge.requiredValue,
        current: switch (badge.id) {
          'first_check' => totalCheckIns,
          'week_warrior' || 'month_master' || 'century_club' => bestStreak,
          'multi_tasker' => habits.length,
          'check_in_50' => totalCheckIns,
          _ => 0,
        },
        unit: switch (badge.id) {
          'first_check' => 'check-in',
          'multi_tasker' => 'habits',
          'check_in_50' => 'check-ins',
          _ => 'days',
        },
      ),
  ];
}

IconData _iconFor(String badgeId) => switch (badgeId) {
  'first_check' => Icons.auto_awesome,
  'week_warrior' => Icons.local_fire_department,
  'month_master' => Icons.calendar_month,
  'century_club' => Icons.diamond_outlined,
  'multi_tasker' => Icons.track_changes,
  'check_in_50' => Icons.bolt,
  _ => Icons.emoji_events_outlined,
};

class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsListProvider);
    final statuses = badgeStatuses(habits);
    final unlockedCount = statuses.where((s) => s.unlocked).length;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Badges')),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            sliver: SliverToBoxAdapter(
              child: Text(
                '$unlockedCount of ${statuses.length} unlocked',
                style: theme.textTheme.titleLarge,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 188,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _BadgeCard(status: statuses[index]),
                childCount: statuses.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.status});

  final BadgeStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final unlocked = status.unlocked;

    final card = Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: unlocked ? cs.primary : cs.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: unlocked ? cs.primary : cs.surfaceContainerHighest,
                  ),
                  child: Icon(
                    _iconFor(status.badge.id),
                    size: 22,
                    color: unlocked ? cs.onPrimary : cs.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                if (unlocked)
                  Icon(Icons.check_circle, size: 20, color: cs.primary),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              status.badge.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 2),
            Text(
              status.badge.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
            const Spacer(),
            if (!unlocked)
              Text(
                status.progressLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              )
            else
              Text(
                'Unlocked',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );

    return Semantics(
      label:
          '${status.badge.name}, ${unlocked ? 'unlocked' : 'locked, ${status.progressLabel}'}',
      child: unlocked ? card : Opacity(opacity: 0.6, child: card),
    );
  }
}
