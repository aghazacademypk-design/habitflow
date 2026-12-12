import 'package:flutter/material.dart';

import 'package:habitflow/core/utils.dart';

const Color kBrand = Color(0xFF6C5CE7);
const Color kDarkBg = Color(0xFF11121B);
const Color kDarkCard = Color(0xFF1C1E2D);
const Color kLightBg = Color(0xFFF4F3FB);
const Color kLightCard = Colors.white;

const LinearGradient kBrandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF8E7CFF), Color(0xFF5B45E0)],
);

const List<Color> kHabitColors = [
  Color(0xFF6C5CE7), // violet
  Color(0xFF00B894), // mint
  Color(0xFFFF6B6B), // coral
  Color(0xFFF9A825), // amber
  Color(0xFF0984E3), // sky
  Color(0xFFE84393), // pink
  Color(0xFFFF8A3D), // orange
  Color(0xFF26A69A), // teal
];

const List<IconData> kHabitIcons = [
  Icons.menu_book_rounded,
  Icons.fitness_center_rounded,
  Icons.code_rounded,
  Icons.water_drop_rounded,
  Icons.self_improvement_rounded,
  Icons.directions_walk_rounded,
  Icons.bedtime_rounded,
  Icons.restaurant_rounded,
  Icons.music_note_rounded,
  Icons.brush_rounded,
  Icons.savings_rounded,
  Icons.favorite_rounded,
  Icons.local_florist_rounded,
  Icons.edit_note_rounded,
  Icons.timer_rounded,
  Icons.star_rounded,
];

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: kBrand, brightness: b)
      .copyWith(primary: kBrand, onPrimary: Colors.white);
  final fieldFill = dark ? const Color(0xFF262839) : const Color(0xFFECEAF8);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? kDarkBg : kLightBg,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: kBrand, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? kDarkCard : Colors.white,
      indicatorColor: alpha(kBrand, 0.18),
      elevation: 0,
      height: 68,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? kDarkCard : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
  );
}
