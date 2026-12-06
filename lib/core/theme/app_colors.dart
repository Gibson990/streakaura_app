import 'package:flutter/material.dart';

/// Daylight palette. Screens must not use these directly; they read colours
/// from `Theme.of(context).colorScheme` (built in `app_theme.dart`).
class AppColors {
  AppColors._();

  static const Color teal = Color(0xFF0F9D8A);

  // Light
  static const Color lightBackground = Color(0xFFF7F8F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E6E3);
  static const Color lightText = Color(0xFF1B1F1E);
  static const Color lightTextSecondary = Color(0xFF5B6662);
  static const Color lightTealContainer = Color(0xFFE3F4F1);
  static const Color lightOnTealContainer = Color(0xFF0A6558);
  static const Color lightMuted = Color(0xFFEEF1EF);

  // Dark
  static const Color darkBackground = Color(0xFF121413);
  static const Color darkSurface = Color(0xFF1B1F1E);
  static const Color darkBorder = Color(0xFF2C3331);
  static const Color darkText = Color(0xFFEDF1EF);
  static const Color darkTextSecondary = Color(0xFFA3AEAA);
  static const Color darkTealContainer = Color(0xFF16352F);
  static const Color darkOnTealContainer = Color(0xFF8FDCCF);
  static const Color darkMuted = Color(0xFF242A28);

  static const Color error = Color(0xFFC62F2F);
  static const Color errorDark = Color(0xFFE5706F);
}
