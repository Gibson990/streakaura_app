import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/models/habit_model.dart';

enum _HabitMenuAction { edit, delete }

class HabitListItem extends StatelessWidget {
  final Habit habit;
  final VoidCallback onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  /// Called by the snackbar Undo. Falls back to [onToggle] when null.
  final VoidCallback? onUndo;

  /// Day this card shows (defaults to today).
  final DateTime? date;

  /// When true the checkbox only shows the state (past or future days).
  final bool readOnly;

  const HabitListItem({
    super.key,
    required this.habit,
    required this.onToggle,
    this.onEdit,
    this.onDelete,
    this.onUndo,
    this.date,
    this.readOnly = false,
  });

  void _handleToggle(BuildContext context, bool isAlreadyCompleted) {
    final goal = habit.goal;
    final newCount = habit.checkInCountOn(date ?? DateTime.now()) + 1;
    HapticFeedback.lightImpact();
    onToggle();

    if (!isAlreadyCompleted) {
      final message = newCount >= goal
          ? 'Streak +1! Tap undo if that was accidental.'
          : '$newCount/$goal done today. Tap undo if that was accidental.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: onUndo ?? onToggle,
            ),
            duration: const Duration(seconds: 3),
          ),
        );
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete habit?'),
        content: Text(
          '"${habit.name}" and its streak history will be removed. '
          'This can\'t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      onDelete?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = date ?? DateTime.now();
    final goal = habit.goal;
    final count = habit.checkInCountOn(day);
    final isCheckedIn = count >= goal;

    // Recalculate streak for display
    habit.calculateCurrentStreak();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final streak = habit.currentStreak < 0 ? 0 : habit.currentStreak;
    final description = habit.description?.trim();
    final reminder = habit.reminderTime;
    final reminderLabel = reminder != null
        ? MaterialLocalizations.of(context).formatTimeOfDay(reminder)
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Text(habit.emoji, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (description != null && description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 14,
                              color: cs.onPrimaryContainer,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '$streak day streak',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: cs.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (goal > 1)
                        Text(
                          '${count > goal ? goal : count}/$goal',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: isCheckedIn
                                ? cs.primary
                                : cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (reminderLabel != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.alarm_rounded,
                              size: 14,
                              color: cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(reminderLabel, style: theme.textTheme.bodySmall),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Checkbox(
              // With a goal above 1 a partly done day shows a dash.
              tristate: goal > 1,
              value: isCheckedIn ? true : (goal > 1 && count > 0 ? null : false),
              onChanged: readOnly
                  ? null
                  : (_) => _handleToggle(context, isCheckedIn),
            ),
            PopupMenuButton<_HabitMenuAction>(
              tooltip: 'Habit options',
              icon: Icon(Icons.more_vert, color: cs.onSurfaceVariant),
              onSelected: (action) {
                switch (action) {
                  case _HabitMenuAction.edit:
                    onEdit?.call();
                  case _HabitMenuAction.delete:
                    _confirmDelete(context);
                }
              },
              itemBuilder: (_) => [
                if (onEdit != null)
                  const PopupMenuItem(
                    value: _HabitMenuAction.edit,
                    child: Text('Edit'),
                  ),
                if (onDelete != null)
                  const PopupMenuItem(
                    value: _HabitMenuAction.delete,
                    child: Text('Delete'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
