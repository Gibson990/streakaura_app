import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';
import '../../data/models/habit_model.dart';
import '../../providers/habit_provider.dart';
import '../../features/habits/presentation/widgets/habit_list_item.dart';
import '../../services/aura_score_service.dart';
import '../../services/gamification_service.dart';
import '../../services/widget_service.dart';
import '../../services/sound_service.dart';
import '../../presentation/widgets/daily_progress_ring.dart';
import '../../presentation/widgets/badge_dialog.dart';
import '../../presentation/widgets/streak_milestone_dialog.dart';
import 'add_edit_habit_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';

/// App shell: bottom navigation with Today, Stats and Settings.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [_TodayTab(), StatsScreen(), SettingsScreen()],
      ),
      floatingActionButton: _tab == 0
          ? FloatingActionButton(
              tooltip: 'Add habit',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddEditHabitScreen()),
                );
              },
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: cs.outline)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today),
              label: 'Today',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Stats',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// The seven days of the week (Monday first) that contains [date].
List<DateTime> weekDaysMondayFirst(DateTime date) {
  final monday = DateTime(date.year, date.month, date.day - (date.weekday - 1));
  return [
    for (var i = 0; i < 7; i++)
      DateTime(monday.year, monday.month, monday.day + i),
  ];
}

class _TodayTab extends ConsumerStatefulWidget {
  const _TodayTab();

  @override
  ConsumerState<_TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends ConsumerState<_TodayTab> {
  DateTime _selected = _dateOnly(DateTime.now());

  String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(habitsListProvider);
    final habitService = ref.read(habitServiceProvider);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = _dateOnly(now);
    final selected = _selected;
    final isToday = selected == today;

    final visible = habits.where((h) {
      if (h.isCheckedInOn(selected)) return true;
      final created = _dateOnly(h.createdAt);
      return h.isScheduledOn(selected) && !created.isAfter(selected);
    }).toList();
    final done = visible.where((h) => h.isCompletedOn(selected)).length;

    var longest = 0;
    for (final h in habits) {
      if (h.longestStreak > longest) longest = h.longestStreak;
    }

    final reminderGapHabits = habits
        .where((habit) => habit.reminderTime == null)
        .toList();
    final reminderHighlight = reminderGapHabits.isNotEmpty
        ? reminderGapHabits.first
        : null;
    final streakRecoveryInsight = _findStreakRecoveryInsight(habits, today);

    // Update widget when habits change
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetService.updateWidget(habits);
    });

    final String title;
    if (isToday) {
      title = 'Today';
    } else if (selected == today.subtract(const Duration(days: 1))) {
      title = 'Yesterday';
    } else if (selected == today.add(const Duration(days: 1))) {
      title = 'Tomorrow';
    } else {
      title = DateFormat('EEEE').format(selected);
    }
    final dateLine = isToday
        ? '${_greeting(now)} · ${DateFormat('EEEE, d MMMM').format(selected)}'
        : DateFormat('EEEE, d MMMM').format(selected);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  dateLine,
                  style: theme.textTheme.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: theme.textTheme.displayLarge?.copyWith(fontSize: 30),
                ),
                const SizedBox(height: 16),
                _WeekStrip(
                  today: today,
                  selected: selected,
                  onSelect: (d) => setState(() => _selected = d),
                ),
                const SizedBox(height: 16),
                if (habits.isNotEmpty) ...[
                  _TodayCard(
                    done: done,
                    total: visible.length,
                    isToday: isToday,
                    longestStreak: longest,
                  ),
                  if (isToday && reminderHighlight != null) ...[
                    const SizedBox(height: 8),
                    _ReminderBanner(
                      habit: reminderHighlight,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                AddEditHabitScreen(habit: reminderHighlight),
                          ),
                        );
                      },
                    ),
                  ],
                  if (isToday && streakRecoveryInsight != null) ...[
                    const SizedBox(height: 12),
                    _StreakRecoveryPanel(
                      insight: streakRecoveryInsight,
                      onRescue: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AddEditHabitScreen(
                              habit: streakRecoveryInsight.habit,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
              ]),
            ),
          ),
          if (habits.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(),
            )
          else if (visible.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Text(
                  'Nothing planned for this day.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final habit = visible[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: HabitListItem(
                      habit: habit,
                      date: selected,
                      readOnly: !isToday,
                      onEdit: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AddEditHabitScreen(habit: habit),
                          ),
                        );
                      },
                      onDelete: () => habitService.deleteHabit(habit.id),
                      onUndo: () => habitService.undoCheckIn(habit),
                      onToggle: () async {
                        final oldStreak = habit.currentStreak;
                        await habitService.toggleCheckIn(habit);
                        await SoundService.playCheckInSound();

                        // Check for streak milestone (7, 30, 100 days)
                        final isMilestone =
                            (habit.currentStreak == 7 && oldStreak < 7) ||
                            (habit.currentStreak == 30 && oldStreak < 30) ||
                            (habit.currentStreak == 100 && oldStreak < 100);

                        if (isMilestone && context.mounted) {
                          await SoundService.playStreakMilestoneSound();
                          await showDialog(
                            context: context,
                            builder: (_) => StreakMilestoneDialog(
                              streak: habit.currentStreak,
                              habitName: habit.name,
                              emoji: habit.emoji,
                            ),
                          );
                        }

                        // Check for badge unlock
                        final allHabits = ref.read(habitsListProvider);
                        final newAuraScore = AuraScoreService.calculateAuraScore(
                          allHabits,
                        );
                        final newBadge =
                            GamificationService.checkNewBadgeUnlocked(
                              habit,
                              allHabits,
                              newAuraScore,
                            );

                        if (newBadge != null && context.mounted) {
                          // Play achievement sound
                          await SoundService.playAchievementSound();
                          await showDialog(
                            context: context,
                            builder: (_) => BadgeDialog(badge: newBadge),
                          );
                        }
                      },
                    ),
                  );
                }, childCount: visible.length),
              ),
            ),
        ],
      ),
    );
  }
}

/// Monday to Sunday of the week that contains today.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.today,
    required this.selected,
    required this.onSelect,
  });

  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final days = weekDaysMondayFirst(today);
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: Semantics(
              button: true,
              selected: day == selected,
              label: DateFormat('EEEE d MMMM').format(day),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onSelect(day),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: day == selected ? cs.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: day == today && day != selected
                        ? Border.all(color: cs.primary)
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('E').format(day),
                        maxLines: 1,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: day == selected
                              ? cs.onPrimary
                              : cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${day.day}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: day == selected ? cs.onPrimary : cs.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.checklist_rounded,
                size: 36,
                color: cs.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No habits yet. Tap + to add one!',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              AppConstants.tagline,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Progress ring with the Daily Quest bar merged in.
class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.done,
    required this.total,
    required this.isToday,
    required this.longestStreak,
  });

  final int done;
  final int total;
  final bool isToday;
  final int longestStreak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allDone = total > 0 && done >= total;
    final left = total - done;
    final String headline;
    final String detail;
    if (total == 0) {
      headline = 'Nothing planned';
      detail = 'No habits for this day';
    } else if (!isToday) {
      headline = '$done of $total done';
      detail = allDone ? 'All habits completed' : '$left not completed';
    } else if (allDone) {
      headline = 'All done!';
      detail = 'Every habit is checked in today';
    } else {
      headline = done == 0 ? 'Let\'s get started.' : 'Nice pace.';
      detail = '$left ${left == 1 ? 'habit' : 'habits'} left today';
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DailyProgressRing(done: done, total: total, size: 88),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(headline, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(detail, style: theme.textTheme.bodyMedium),
                      if (longestStreak > 0)
                        Text(
                          'Longest streak: $longestStreak ${longestStreak == 1 ? 'day' : 'days'}',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Daily Quest',
                    style: theme.textTheme.labelLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '$done/${total == 0 ? 1 : total} completed',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : (done / total).clamp(0.0, 1.0),
                minHeight: 6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One compact line shown for a habit that has no reminder.
class _ReminderBanner extends StatelessWidget {
  const _ReminderBanner({required this.habit, required this.onTap});

  final Habit habit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          child: Row(
            children: [
              Icon(Icons.alarm_rounded, size: 16, color: cs.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'No reminder for ${habit.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              TextButton(
                onPressed: onTap,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: const Text('Add'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

_StreakRecoveryInsight? _findStreakRecoveryInsight(
  List<Habit> habits,
  DateTime todayMidnight,
) {
  _StreakRecoveryInsight? best;

  for (final habit in habits) {
    final uniqueDays = habit.completedDays;
    if (uniqueDays.isEmpty) continue;

    final lastCheckIn = uniqueDays.last;
    final daysSince = todayMidnight.difference(lastCheckIn).inDays;

    if (daysSince < 1 || daysSince > 5) {
      continue;
    }

    final priorStreak = _recentStreakLength(uniqueDays);
    if (priorStreak < 3) {
      continue;
    }

    final insight = _StreakRecoveryInsight(
      habit: habit,
      daysMissed: daysSince,
      priorStreakLength: priorStreak,
    );

    if (best == null) {
      best = insight;
      continue;
    }

    final bestScore = best.score;
    final candidateScore = insight.score;
    if (candidateScore > bestScore ||
        (candidateScore == bestScore &&
            insight.daysMissed < best.daysMissed)) {
      best = insight;
    }
  }

  return best;
}

int _recentStreakLength(List<DateTime> sortedDays) {
  if (sortedDays.isEmpty) return 0;

  int streak = 1;
  for (int i = sortedDays.length - 1; i > 0; i--) {
    final current = sortedDays[i];
    final previous = sortedDays[i - 1];
    if (current.difference(previous).inDays == 1) {
      streak++;
    } else {
      break;
    }
  }
  return streak;
}

class _StreakRecoveryPanel extends StatelessWidget {
  const _StreakRecoveryPanel({required this.insight, required this.onRescue});

  final _StreakRecoveryInsight insight;
  final VoidCallback onRescue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final daysMissed = insight.daysMissed;
    final missDescription = daysMissed == 1
        ? 'Missed yesterday'
        : 'Missed $daysMissed days';

    final encouragement = daysMissed <= 2
        ? 'You can still save this streak. One check-in brings it back.'
        : 'Restart today and rebuild that momentum.';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${insight.habit.emoji} ${insight.habit.name} streak paused',
              style: theme.textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Chip(
                  label: Text(missDescription),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  label: Text('${insight.priorStreakLength} day run'),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(encouragement, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: onRescue,
                  child: const Text('Plan a comeback'),
                ),
                OutlinedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'You got this! Try stacking ${insight.habit.emoji} after another habit to stay consistent.',
                          ),
                          duration: const Duration(seconds: 4),
                        ),
                      );
                  },
                  child: Text(
                    'Need a pep talk',
                    style: TextStyle(color: cs.onSurface),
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

class _StreakRecoveryInsight {
  const _StreakRecoveryInsight({
    required this.habit,
    required this.daysMissed,
    required this.priorStreakLength,
  });

  final Habit habit;
  final int daysMissed;
  final int priorStreakLength;

  int get score => (priorStreakLength * 100) - (daysMissed * 5);
}
