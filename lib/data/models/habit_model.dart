import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'habit_model.g.dart';

@HiveType(typeId: 0)
class Habit extends HiveObject {
  @HiveField(0)
  String id;
  
  @HiveField(1)
  String name;
  
  @HiveField(2)
  String emoji;
  
  @HiveField(3)
  String? description;
  
  @HiveField(4)
  DateTime createdAt;
  
  @HiveField(5)
  List<DateTime> checkIns;
  
  @HiveField(6)
  TimeOfDay? reminderTime;
  
  @HiveField(7)
  bool isDaily;
  
  @HiveField(8)
  int weeklyGoal;
  
  @HiveField(9)
  int currentStreak;
  
  @HiveField(10)
  String template;

  /// Weekdays this habit repeats on (DateTime.monday..sunday = 1..7).
  /// null or empty means every day. Added later: old saved habits read null.
  @HiveField(11)
  List<int>? repeatDays;

  /// Times per day the user aims for. Old saved habits read 1.
  @HiveField(12)
  int dailyGoal;
  
  Habit({
    required this.id,
    required this.name,
    required this.emoji,
    this.description,
    required this.createdAt,
    required this.checkIns,
    this.reminderTime,
    this.isDaily = true,
    this.weeklyGoal = 7,
    this.currentStreak = 0,
    this.template = 'custom',
    this.repeatDays,
    this.dailyGoal = 1,
  });

  /// Whether this habit is planned for [date] (based on [repeatDays]).
  bool isScheduledOn(DateTime date) {
    final days = repeatDays;
    return days == null || days.isEmpty || days.contains(date.weekday);
  }

  /// Whether any check-in (even a partial one) exists on the day of [date].
  bool isCheckedInOn(DateTime date) => checkIns.any(
    (d) => d.year == date.year && d.month == date.month && d.day == date.day,
  );

  /// Taps needed to complete a day. Old habits and bad values count as 1.
  int get goal => dailyGoal < 1 ? 1 : dailyGoal;

  /// Number of check-ins (taps) recorded on the day of [date].
  int checkInCountOn(DateTime date) => checkIns
      .where(
        (d) =>
            d.year == date.year && d.month == date.month && d.day == date.day,
      )
      .length;

  /// A day is complete once it has [goal] check-ins.
  bool isCompletedOn(DateTime date) => checkInCountOn(date) >= goal;

  /// Sorted calendar days that reached the daily goal.
  List<DateTime> get completedDays {
    final counts = <DateTime, int>{};
    for (final d in checkIns) {
      final day = DateTime(d.year, d.month, d.day);
      counts[day] = (counts[day] ?? 0) + 1;
    }
    final needed = goal;
    return counts.entries
        .where((e) => e.value >= needed)
        .map((e) => e.key)
        .toList()
      ..sort();
  }

  int get longestStreak {
    if (checkIns.isEmpty) return 0;
    
    int maxStreak = 0;
    int current = 0;
    DateTime? lastDate;
    
    // Sort and normalize dates to midnight for accurate streak calculation
    final sortedDates = completedDays;
    
    for (var date in sortedDates) {
      if (lastDate == null) {
        current = 1;
      } else {
        // Check if the current date is the day after the last date
        final difference = date.difference(lastDate).inDays;
        if (difference == 1) {
          current++;
        } else if (difference > 1) {
          maxStreak = current > maxStreak ? current : maxStreak;
          current = 1;
        }
      }
      lastDate = date;
    }
    
    return current > maxStreak ? current : maxStreak;
  }

  void calculateCurrentStreak() {
    if (checkIns.isEmpty) {
      currentStreak = 0;
      return;
    }
    
    // Normalize check-in dates to midnight and get unique days
    final uniqueCheckInDays = completedDays;
    
    if (uniqueCheckInDays.isEmpty) {
      currentStreak = 0;
      return;
    }
    
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    
    // Check if the last check-in was today or yesterday
    final lastCheckInDay = uniqueCheckInDays.last;
    
    if (lastCheckInDay.isBefore(todayMidnight.subtract(const Duration(days: 1)))) {
      // Last check-in was before yesterday, streak is 0
      currentStreak = 0;
      return;
    }
    
    int streak = 0;
    DateTime streakDate = todayMidnight;
    
    // If the last check-in was today, start counting from today
    if (lastCheckInDay.isAtSameMomentAs(todayMidnight)) {
      streakDate = todayMidnight;
    } else if (lastCheckInDay.isAtSameMomentAs(todayMidnight.subtract(const Duration(days: 1)))) {
      // If the last check-in was yesterday, start counting from yesterday
      streakDate = todayMidnight.subtract(const Duration(days: 1));
    } else {
      // Should not happen based on the check above, but as a fallback
      currentStreak = 0;
      return;
    }
    
    // Iterate backwards from the starting streakDate
    for (int i = uniqueCheckInDays.length - 1; i >= 0; i--) {
      final checkDay = uniqueCheckInDays[i];
      
      if (checkDay.isAtSameMomentAs(streakDate)) {
        streak++;
        streakDate = streakDate.subtract(const Duration(days: 1));
      } else if (checkDay.isBefore(streakDate)) {
        // The checkDay is before the expected streakDate, so the streak is broken
        break;
      }
      // If checkDay is after streakDate, it means we missed a day, but the initial check should handle this.
    }
    
    currentStreak = streak;
  }
}
