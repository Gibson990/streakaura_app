import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/habit_model.dart';
import '../../providers/habit_provider.dart';
import '../../features/pro/premium_gate.dart';
import '../../services/notification_service.dart';
import 'paywall_screen.dart';

enum _RepeatMode { everyDay, weekdays, custom }

const List<String> _iconChoices = [
  '✨', '🏃', '📚', '💧', '🧘', '🥗', '😴', '🎯',
  '🎨', '🎵', '💪', '🧠', '🌱', '☀️', '📝', '🚴',
];

const List<String> _weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

class AddEditHabitScreen extends ConsumerStatefulWidget {
  const AddEditHabitScreen({super.key, this.habit});

  final Habit? habit;

  @override
  ConsumerState<AddEditHabitScreen> createState() => _AddEditHabitScreenState();
}

class _AddEditHabitScreenState extends ConsumerState<AddEditHabitScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String _emoji = '✨';
  _RepeatMode _repeatMode = _RepeatMode.everyDay;
  final Set<int> _customDays = <int>{};
  int _dailyGoal = 1;
  TimeOfDay? _reminderTime;
  String? _repeatError;

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    if (habit != null) {
      _nameController.text = habit.name;
      _descController.text = habit.description ?? '';
      _emoji = habit.emoji.isEmpty ? '✨' : habit.emoji;
      _reminderTime = habit.reminderTime;
      _dailyGoal = habit.dailyGoal < 1 ? 1 : habit.dailyGoal;
      final days = habit.repeatDays;
      if (days == null || days.isEmpty || days.toSet().length == 7) {
        _repeatMode = _RepeatMode.everyDay;
      } else if (days.toSet().containsAll([1, 2, 3, 4, 5]) && days.length == 5) {
        _repeatMode = _RepeatMode.weekdays;
      } else {
        _repeatMode = _RepeatMode.custom;
        _customDays.addAll(days);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  /// Weekdays to store, or null for every day.
  List<int>? get _selectedRepeatDays {
    switch (_repeatMode) {
      case _RepeatMode.everyDay:
        return null;
      case _RepeatMode.weekdays:
        return [1, 2, 3, 4, 5];
      case _RepeatMode.custom:
        if (_customDays.length == 7) return null;
        return _customDays.toList()..sort();
    }
  }

  Future<void> _pickReminder() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? TimeOfDay.now(),
    );
    if (time != null && mounted) {
      setState(() => _reminderTime = time);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_repeatMode == _RepeatMode.custom && _customDays.isEmpty) {
      setState(() => _repeatError = 'Pick at least one day');
      return;
    }
    final habitService = ref.read(habitServiceProvider);
    final habits = ref.read(habitsListProvider);
    if (!PremiumGate.isPremium &&
        habits.length >= AppConstants.freeHabitLimit &&
        widget.habit == null) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Premium required'),
            content: Text(
              'Free plan allows ${AppConstants.freeHabitLimit} habits. Upgrade to add more.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Not now'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PaywallScreen()),
                  );
                },
                child: const Text('Upgrade'),
              ),
            ],
          ),
        );
      }
      return;
    }
    final isEditing = widget.habit != null;
    final repeatDays = _selectedRepeatDays;
    final isDaily = repeatDays == null;
    final weeklyGoal = repeatDays?.length ?? 7;
    final description = _descController.text.trim();

    if (isEditing) {
      // Update existing habit
      final habit = widget.habit!
        ..name = _nameController.text.trim()
        ..emoji = _emoji
        ..description = description.isEmpty ? null : description
        ..isDaily = isDaily
        ..weeklyGoal = weeklyGoal
        ..repeatDays = repeatDays
        ..dailyGoal = _dailyGoal
        ..reminderTime = _reminderTime;

      await habitService.addHabit(habit);

      // Cancel old notification and schedule new one if time changed
      if (habit.reminderTime != null) {
        await NotificationService.instance.cancelReminder(habit.id.hashCode);
        await NotificationService.instance.scheduleHabitReminder(
          id: habit.id.hashCode,
          habitName: habit.name,
          emoji: habit.emoji,
          hour: habit.reminderTime!.hour,
          minute: habit.reminderTime!.minute,
        );
      } else {
        // Cancel notification if reminder was removed
        await NotificationService.instance.cancelReminder(habit.id.hashCode);
      }
    } else {
      // Create new habit
      final habit = Habit(
        id: const Uuid().v4(),
        name: _nameController.text.trim(),
        emoji: _emoji,
        description: description.isEmpty ? null : description,
        createdAt: DateTime.now(),
        checkIns: [],
        isDaily: isDaily,
        weeklyGoal: weeklyGoal,
        repeatDays: repeatDays,
        dailyGoal: _dailyGoal,
        currentStreak: 0,
        template: 'custom',
        reminderTime: _reminderTime,
      );

      await habitService.addHabit(habit);

      // Schedule notification if reminder time is set
      if (habit.reminderTime != null) {
        await NotificationService.instance.scheduleHabitReminder(
          id: habit.id.hashCode,
          habitName: habit.name,
          emoji: habit.emoji,
          hour: habit.reminderTime!.hour,
          minute: habit.reminderTime!.minute,
        );
      }
    }

    if (mounted) Navigator.of(context).pop();
  }

  Widget _sectionLabel(String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(letterSpacing: 0.8),
      ),
    );
  }

  Widget _boxRow({required Widget child, VoidCallback? onTap}) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final icons = _iconChoices.contains(_emoji)
        ? _iconChoices
        : [_emoji, ..._iconChoices];

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: TextButton.styleFrom(
                      foregroundColor: cs.onSurfaceVariant,
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Cancel'),
                  ),
                ),
                const Gap(4),
                Text(
                  widget.habit == null ? 'New habit' : 'Edit habit',
                  style: theme.textTheme.displayLarge?.copyWith(fontSize: 28),
                ),
                const Gap(20),
                _sectionLabel('NAME'),
                TextFormField(
                  controller: _nameController,
                  style: theme.textTheme.bodyLarge,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Evening walk'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter a habit name'
                      : null,
                ),
                const Gap(20),
                _sectionLabel('DESCRIPTION'),
                TextFormField(
                  controller: _descController,
                  style: theme.textTheme.bodyLarge,
                  decoration: const InputDecoration(
                    hintText: 'Short note (optional)',
                  ),
                  maxLines: 2,
                ),
                const Gap(20),
                _sectionLabel('ICON'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final icon in icons)
                      Semantics(
                        button: true,
                        selected: icon == _emoji,
                        label: 'Icon $icon',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() => _emoji = icon),
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: icon == _emoji
                                  ? cs.primaryContainer
                                  : cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: icon == _emoji
                                    ? cs.primary
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              icon,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const Gap(20),
                _sectionLabel('REPEAT'),
                // One row at any width: the three chips share the space.
                Row(
                  children: [
                    for (final entry in const {
                      _RepeatMode.everyDay: 'Every day',
                      _RepeatMode.weekdays: 'Weekdays',
                      _RepeatMode.custom: 'Custom',
                    }.entries) ...[
                      if (entry.key != _RepeatMode.everyDay)
                        const SizedBox(width: 6),
                      Expanded(
                        child: ChoiceChip(
                          label: SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(entry.value),
                            ),
                          ),
                          selected: _repeatMode == entry.key,
                          showCheckmark: false,
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                          ),
                          selectedColor: cs.onSurface,
                          labelStyle: theme.textTheme.labelLarge?.copyWith(
                            color: _repeatMode == entry.key
                                ? cs.surface
                                : cs.onSurface,
                          ),
                          onSelected: (_) => setState(() {
                            _repeatMode = entry.key;
                            _repeatError = null;
                          }),
                        ),
                      ),
                    ],
                  ],
                ),
                if (_repeatMode == _RepeatMode.custom) ...[
                  const Gap(12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var day = 1; day <= 7; day++)
                        Semantics(
                          button: true,
                          selected: _customDays.contains(day),
                          label: 'Weekday $day',
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => setState(() {
                              _repeatError = null;
                              if (!_customDays.add(day)) {
                                _customDays.remove(day);
                              }
                            }),
                            child: Container(
                              width: 38,
                              height: 38,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _customDays.contains(day)
                                    ? cs.primary
                                    : cs.surfaceContainerHighest,
                              ),
                              child: Text(
                                _weekdayLetters[day - 1],
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: _customDays.contains(day)
                                      ? cs.onPrimary
                                      : cs.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (_repeatError != null) ...[
                  const Gap(8),
                  Text(
                    _repeatError!,
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
                  ),
                ],
                const Gap(20),
                _sectionLabel('REMINDER'),
                _boxRow(
                  onTap: _pickReminder,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _reminderTime != null
                              ? _reminderTime!.format(context)
                              : 'No reminder',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      Switch(
                        value: _reminderTime != null,
                        onChanged: (on) {
                          if (on) {
                            _pickReminder();
                          } else {
                            setState(() => _reminderTime = null);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const Gap(20),
                _sectionLabel('DAILY GOAL'),
                _boxRow(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _dailyGoal == 1 ? '1 time' : '$_dailyGoal times',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Decrease',
                        visualDensity: VisualDensity.compact,
                        onPressed: _dailyGoal > 1
                            ? () => setState(() => _dailyGoal--)
                            : null,
                        icon: const Icon(Icons.remove),
                      ),
                      IconButton(
                        tooltip: 'Increase',
                        visualDensity: VisualDensity.compact,
                        onPressed: _dailyGoal < 10
                            ? () => setState(() => _dailyGoal++)
                            : null,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ),
                const Gap(28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Save habit'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
