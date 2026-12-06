import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:streakaura_app/core/constants/app_constants.dart';
import 'package:streakaura_app/core/theme/app_theme.dart';
import 'package:streakaura_app/data/models/habit_model.dart';
import 'package:streakaura_app/data/repositories/habit_repository.dart';
import 'package:streakaura_app/presentation/screens/add_edit_habit_screen.dart';
import 'package:streakaura_app/presentation/screens/badges_screen.dart';
import 'package:streakaura_app/presentation/screens/home_screen.dart';
import 'package:streakaura_app/presentation/screens/onboarding_screen.dart';
import 'package:streakaura_app/presentation/screens/paywall_screen.dart';
import 'package:streakaura_app/presentation/screens/settings_screen.dart';
import 'package:streakaura_app/presentation/screens/stats_screen.dart';
import 'package:streakaura_app/presentation/screens/templates_screen.dart';
import 'package:streakaura_app/providers/habit_provider.dart';
import 'package:streakaura_app/services/sound_service.dart';
import 'package:streakaura_app/utils/time_of_day_adapter.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = await Directory.systemTemp.createTemp('streakaura_layout_test');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(HabitAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(TimeOfDayAdapter());
    }
    final box = await Hive.openBox<Habit>(AppConstants.habitsBox);
    await Hive.openBox(AppConstants.settingsBox);
    SoundService.configure(enabled: false);
    await box.put(
      'h1',
      Habit(
        id: 'h1',
        name: 'A very long habit name that should be cut off with an ellipsis',
        emoji: '🏃',
        description: 'A long description that must stay readable and not overflow',
        createdAt: DateTime.now(),
        checkIns: [],
      ),
    );
    await box.put(
      'h2',
      Habit(
        id: 'h2',
        name: 'Read',
        emoji: '📚',
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
        checkIns: [
          DateTime.now(),
          DateTime.now().subtract(const Duration(days: 1)),
          DateTime.now().subtract(const Duration(days: 3)),
        ],
        reminderTime: const TimeOfDay(hour: 7, minute: 30),
        repeatDays: [1, 2, 3, 4, 5, 6, 7],
        dailyGoal: 3,
      ),
    );
  });

  tearDownAll(() async {
    await Hive.deleteBoxFromDisk(AppConstants.settingsBox);
    await Hive.deleteBoxFromDisk(AppConstants.habitsBox);
    await tempDir.delete(recursive: true);
  });

  Widget app(Widget home, ThemeMode mode) => ProviderScope(
    overrides: [
      authStateProvider.overrideWith((ref) => Stream<String?>.value(null)),
      habitRepositoryProvider.overrideWith(
        (ref) => HabitRepository(Hive.box<Habit>(AppConstants.habitsBox)),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: mode,
      home: home,
    ),
  );

  final screens = <String, Widget Function()>{
    'onboarding': () => const OnboardingScreen(),
    'home': () => const HomeScreen(),
    'paywall': () => const PaywallScreen(),
    'templates': () => const TemplatesScreen(),
    'settings': () => const SettingsScreen(),
    'stats': () => const StatsScreen(),
    'badges': () => const BadgesScreen(),
    'add habit': () => const AddEditHabitScreen(),
    'edit habit': () =>
        AddEditHabitScreen(habit: Hive.box<Habit>(AppConstants.habitsBox).get('h1')),
  };

  for (final width in [342.0, 412.0]) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      for (final entry in screens.entries) {
        testWidgets('${entry.key} at ${width.toInt()}px ${mode.name}: no overflow', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width, 780);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(app(entry.value(), mode));
          await tester.pump(const Duration(milliseconds: 500));
          expect(tester.takeException(), isNull);

          if (entry.key == 'onboarding') {
            for (var i = 0; i < 3; i++) {
              await tester.tap(find.text('Next'));
              await tester.pump(const Duration(milliseconds: 500));
              expect(tester.takeException(), isNull);
            }
          }
        });
      }
    }
  }
  for (final width in [342.0, 412.0]) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('bottom bar tabs and week strip at ${width.toInt()}px ${mode.name}: no overflow', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(app(const HomeScreen(), mode));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        expect(find.byType(NavigationBar), findsOneWidget);

        // Tap a past day in the week strip, then the day after today.
        final yesterday = DateTime.now().subtract(const Duration(days: 1));
        await tester.tap(find.text('${yesterday.day}').first);
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);

        // Visit each tab.
        for (final label in ['Stats', 'Settings', 'Today']) {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(label),
            ),
          );
          await tester.pump(const Duration(milliseconds: 500));
          expect(tester.takeException(), isNull, reason: 'tab $label');
        }
      });

      testWidgets('add habit custom repeat at ${width.toInt()}px ${mode.name}: no overflow', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(app(const AddEditHabitScreen(), mode));
        await tester.pump(const Duration(milliseconds: 300));
        // Every day, Weekdays and Custom sit on the same row.
        final everyDayY = tester.getTopLeft(find.text('Every day')).dy;
        // (Small tolerance: text may be scaled down to fit.)
        expect(
          tester.getTopLeft(find.text('Weekdays')).dy,
          closeTo(everyDayY, 4),
        );
        expect(
          tester.getTopLeft(find.text('Custom')).dy,
          closeTo(everyDayY, 4),
        );
        await tester.tap(find.text('Custom'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
