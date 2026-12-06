import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:streakaura_app/core/constants/app_constants.dart';
import 'package:streakaura_app/core/theme/app_theme.dart';
import 'package:streakaura_app/data/models/habit_model.dart';
import 'package:streakaura_app/data/repositories/habit_repository.dart';
import 'package:streakaura_app/presentation/screens/badges_screen.dart';
import 'package:streakaura_app/presentation/screens/home_screen.dart';
import 'package:streakaura_app/providers/habit_provider.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = await Directory.systemTemp.createTemp('streakaura_week_test');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(HabitAdapter());
    await Hive.openBox<Habit>(AppConstants.habitsBox);
    await Hive.openBox(AppConstants.settingsBox);
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  group('week starts on Monday', () {
    void expectWeek(DateTime input, DateTime monday) {
      final days = weekDaysMondayFirst(input);
      expect(days.length, 7);
      expect(days.first, monday);
      expect(days.first.weekday, DateTime.monday);
      expect(days.last.weekday, DateTime.sunday);
      expect(days.contains(DateTime(input.year, input.month, input.day)), isTrue);
    }

    test('Saturday', () => expectWeek(DateTime(2026, 12, 5), DateTime(2026, 11, 30)));
    test('Sunday belongs to the week that started the Monday before', () {
      expectWeek(DateTime(2026, 12, 6), DateTime(2026, 11, 30));
    });
    test('Monday starts its own week', () {
      expectWeek(DateTime(2026, 12, 7), DateTime(2026, 12, 7));
    });
    test('across a year boundary', () {
      expectWeek(DateTime(2027, 1, 1), DateTime(2026, 12, 28));
    });

    testWidgets('Today strip shows Mon to Sun left to right', (tester) async {
      tester.view.physicalSize = const Size(412, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream<String?>.value(null)),
            habitRepositoryProvider.overrideWith(
              (ref) => HabitRepository(Hive.box<Habit>(AppConstants.habitsBox)),
            ),
          ],
          child: MaterialApp(theme: AppTheme.lightTheme, home: const HomeScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      final xs = [
        for (final label in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
          tester.getCenter(find.text(label)).dx,
      ];
      for (var i = 1; i < xs.length; i++) {
        expect(xs[i], greaterThan(xs[i - 1]), reason: 'day ${i + 1} is right of day $i');
      }
    });
  });

  group('badge progress', () {
    Habit habit(String id, List<DateTime> checkIns) => Habit(
      id: id,
      name: id,
      emoji: '📚',
      createdAt: DateTime.now().subtract(const Duration(days: 40)),
      checkIns: checkIns,
    );

    test('reports six badges with progress toward each', () {
      final now = DateTime.now();
      final statuses = badgeStatuses([
        habit('a', [
          now,
          now.subtract(const Duration(days: 1)),
          now.subtract(const Duration(days: 2)),
        ]),
      ]);
      expect(statuses.length, 6);
      final week = statuses.firstWhere((s) => s.badge.id == 'week_warrior');
      expect(week.unlocked, isFalse);
      expect(week.progressLabel, '3 of 7 days');
      final first = statuses.firstWhere((s) => s.badge.id == 'first_check');
      expect(first.unlocked, isTrue);
      final fifty = statuses.firstWhere((s) => s.badge.id == 'check_in_50');
      expect(fifty.progressLabel, '3 of 50 check-ins');
    });
  });
}
