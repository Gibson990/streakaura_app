import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:streakaura_app/data/models/habit_model.dart';
import 'package:streakaura_app/utils/time_of_day_adapter.dart';

/// Copy of the habit adapter as it was before `repeatDays` and `dailyGoal`
/// existed: it writes only fields 0-10.
class _LegacyHabitAdapter extends TypeAdapter<Habit> {
  @override
  final int typeId = 0;

  @override
  Habit read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, Habit obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.emoji)
      ..writeByte(3)
      ..write(obj.description)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.checkIns)
      ..writeByte(6)
      ..write(obj.reminderTime)
      ..writeByte(7)
      ..write(obj.isDaily)
      ..writeByte(8)
      ..write(obj.weeklyGoal)
      ..writeByte(9)
      ..write(obj.currentStreak)
      ..writeByte(10)
      ..write(obj.template);
  }
}

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('streakaura_compat_test');
    Hive.init(tempDir.path);
    Hive.registerAdapter(TimeOfDayAdapter());
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('habit saved in the old format loads as every day with goal 1', () async {
    final checkIn = DateTime(2026, 12, 4, 8, 30);

    // 1) Save with the OLD adapter (no repeatDays, no dailyGoal).
    Hive.registerAdapter(_LegacyHabitAdapter());
    final oldBox = await Hive.openBox<Habit>('legacy_habits');
    await oldBox.put(
      'old1',
      Habit(
        id: 'old1',
        name: 'Old habit',
        emoji: '📚',
        description: 'saved before Run 4',
        createdAt: DateTime(2026, 11, 1),
        checkIns: [checkIn],
        reminderTime: const TimeOfDay(hour: 7, minute: 30),
        isDaily: true,
        weeklyGoal: 7,
        currentStreak: 1,
        template: 'custom',
      ),
    );
    await oldBox.close();

    // 2) Read it back with the CURRENT adapter.
    Hive.registerAdapter(HabitAdapter(), override: true);
    final newBox = await Hive.openBox<Habit>('legacy_habits');
    final habit = newBox.get('old1')!;

    expect(habit.name, 'Old habit');
    expect(habit.description, 'saved before Run 4');
    expect(habit.checkIns, [checkIn]);
    expect(habit.reminderTime, const TimeOfDay(hour: 7, minute: 30));
    expect(habit.currentStreak, 1);
    // New fields fall back to their defaults.
    expect(habit.repeatDays, isNull);
    expect(habit.dailyGoal, 1);
    // Null repeatDays means every day of the week.
    for (var weekday = 1; weekday <= 7; weekday++) {
      expect(habit.isScheduledOn(DateTime(2026, 12, 6 + weekday)), isTrue);
    }
    expect(habit.isCheckedInOn(checkIn), isTrue);
    // Old habits count as goal 1: one check-in completes the day.
    expect(habit.goal, 1);
    expect(habit.isCompletedOn(checkIn), isTrue);
    expect(habit.completedDays, [DateTime(2026, 12, 4)]);

    await newBox.close();
  });

  test('new fields round-trip with the current adapter', () async {
    final box = await Hive.openBox<Habit>('new_habits');
    await box.put(
      'new1',
      Habit(
        id: 'new1',
        name: 'New habit',
        emoji: '🏃',
        createdAt: DateTime(2026, 12, 1),
        checkIns: [],
        repeatDays: [1, 3, 5],
        dailyGoal: 3,
      ),
    );
    await box.close();

    final reopened = await Hive.openBox<Habit>('new_habits');
    final habit = reopened.get('new1')!;
    expect(habit.repeatDays, [1, 3, 5]);
    expect(habit.dailyGoal, 3);
    expect(habit.isScheduledOn(DateTime(2026, 12, 7)), isTrue); // Monday
    expect(habit.isScheduledOn(DateTime(2026, 12, 8)), isFalse); // Tuesday
    await reopened.close();
  });
}
