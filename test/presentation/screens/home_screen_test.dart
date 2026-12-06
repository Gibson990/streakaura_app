import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:streakaura_app/core/constants/app_constants.dart';
import 'package:streakaura_app/data/models/habit_model.dart';
import 'package:streakaura_app/presentation/screens/home_screen.dart';
import 'package:streakaura_app/data/repositories/habit_repository.dart';
import 'package:streakaura_app/providers/habit_provider.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('streakaura_test');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(HabitAdapter());
    }
    await Hive.openBox<Habit>(AppConstants.habitsBox);
    await Hive.openBox(AppConstants.settingsBox);
  });

  tearDownAll(() async {
    await Hive.deleteBoxFromDisk(AppConstants.habitsBox);
    await Hive.deleteBoxFromDisk(AppConstants.settingsBox);
    await tempDir.delete(recursive: true);
  });

  testWidgets('HomeScreen displays empty state when no habits', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream<String?>.value(null)),
          habitRepositoryProvider.overrideWith(
            (ref) => HabitRepository(Hive.box<Habit>(AppConstants.habitsBox)),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(find.text('No habits yet. Tap + to add one!'), findsOneWidget);
    expect(find.text('Your Daily Glow, One Streak at a Time'), findsOneWidget);
  });

  testWidgets('HomeScreen has floating action button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream<String?>.value(null)),
          habitRepositoryProvider.overrideWith(
            (ref) => HabitRepository(Hive.box<Habit>(AppConstants.habitsBox)),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('HomeScreen has settings tab in the bottom bar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream<String?>.value(null)),
          habitRepositoryProvider.overrideWith(
            (ref) => HabitRepository(Hive.box<Habit>(AppConstants.habitsBox)),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    // Settings now lives in the bottom navigation bar.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
