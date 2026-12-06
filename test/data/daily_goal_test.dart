import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:streakaura_app/data/models/habit_model.dart';
import 'package:streakaura_app/data/repositories/habit_repository.dart';
import 'package:streakaura_app/providers/habit_provider.dart';
import 'package:streakaura_app/services/sound_service.dart';

void main() {
  late Directory tempDir;
  late Box<Habit> box;
  late HabitService service;

  Habit make(String id, {int goal = 1, List<DateTime>? checkIns}) => Habit(
    id: id,
    name: 'Habit $id',
    emoji: '📚',
    createdAt: DateTime.now().subtract(const Duration(days: 30)),
    checkIns: checkIns ?? [],
    dailyGoal: goal,
  );

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SoundService.configure(enabled: false);
    tempDir = await Directory.systemTemp.createTemp('streakaura_goal_test');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(HabitAdapter());
    box = await Hive.openBox<Habit>('goal_habits');
    service = HabitService(HabitRepository(box));
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  group('daily goal N needs N taps', () {
    test('goal 3: day completes only on the third tap', () async {
      final habit = make('g3', goal: 3);
      await service.addHabit(habit);
      final today = DateTime.now();

      await service.toggleCheckIn(habit);
      await service.toggleCheckIn(habit);
      expect(habit.checkInCountOn(today), 2);
      expect(habit.isCompletedOn(today), isFalse);
      expect(habit.currentStreak, 0);

      await service.toggleCheckIn(habit);
      expect(habit.checkInCountOn(today), 3);
      expect(habit.isCompletedOn(today), isTrue);
      expect(habit.currentStreak, 1);
    });

    test('tapping a completed day steps back one', () async {
      final habit = make('g3b', goal: 3);
      await service.addHabit(habit);
      final today = DateTime.now();
      for (var i = 0; i < 3; i++) {
        await service.toggleCheckIn(habit);
      }
      expect(habit.isCompletedOn(today), isTrue);

      await service.toggleCheckIn(habit);
      expect(habit.checkInCountOn(today), 2);
      expect(habit.isCompletedOn(today), isFalse);
      expect(habit.currentStreak, 0);
    });

    test('undo removes only the last tap', () async {
      final habit = make('g3c', goal: 3);
      await service.addHabit(habit);
      await service.toggleCheckIn(habit);
      await service.toggleCheckIn(habit);
      await service.undoCheckIn(habit);
      expect(habit.checkInCountOn(DateTime.now()), 1);
    });

    test('streak counts only days that reached the goal', () async {
      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));
      final twoDaysAgo = now.subtract(const Duration(days: 2));
      final habit = make(
        'g3d',
        goal: 3,
        checkIns: [
          // two days ago: only 1 of 3 (not complete)
          twoDaysAgo,
          // yesterday: 3 of 3 (complete)
          yesterday,
          yesterday,
          yesterday,
          // today: 1 of 3 (not complete)
          now,
        ],
      );
      habit.calculateCurrentStreak();
      expect(habit.completedDays.length, 1);
      expect(habit.currentStreak, 1);
      expect(habit.longestStreak, 1);
    });
  });

  group('goal 1 behaves as before', () {
    test('toggle checks and unchecks the day', () async {
      final habit = make('g1');
      await service.addHabit(habit);
      final today = DateTime.now();

      await service.toggleCheckIn(habit);
      expect(habit.isCompletedOn(today), isTrue);
      expect(habit.currentStreak, 1);

      await service.toggleCheckIn(habit);
      expect(habit.isCompletedOn(today), isFalse);
      expect(habit.checkIns, isEmpty);
      expect(habit.currentStreak, 0);
    });

    test('old habits and invalid goals count as goal 1', () {
      expect(make('a').goal, 1);
      expect(make('b', goal: 0).goal, 1);
      expect(make('c', goal: -2).goal, 1);
    });
  });
}
