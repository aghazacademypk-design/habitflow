import 'package:flutter/material.dart';

class AppUser {
  final int id;
  final String name;
  final DateTime createdAt;

  const AppUser({required this.id, required this.name, required this.createdAt});

  factory AppUser.fromMap(Map<String, Object?> m) => AppUser(
        id: m['id'] as int,
        name: m['name'] as String,
        createdAt: DateTime.tryParse((m['created_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class Habit {
  final int id;
  final int userId;
  final String name;
  final int color; // ARGB value
  final int icon; // index into kHabitIcons
  final int goal; // daily target (counts per day)
  final bool paused;
  final DateTime createdAt;
  final int position;

  const Habit({
    required this.id,
    required this.userId,
    required this.name,
    required this.color,
    required this.icon,
    required this.goal,
    required this.paused,
    required this.createdAt,
    required this.position,
  });

  factory Habit.fromMap(Map<String, Object?> m) => Habit(
        id: m['id'] as int,
        userId: m['user_id'] as int,
        name: m['name'] as String,
        color: m['color'] as int,
        icon: m['icon'] as int,
        goal: m['goal'] as int,
        paused: (m['paused'] as int) == 1,
        createdAt: DateTime.tryParse((m['created_at'] as String?) ?? '') ?? DateTime.now(),
        position: m['position'] as int,
      );

  Habit copyWith({String? name, int? color, int? icon, int? goal, bool? paused}) => Habit(
        id: id,
        userId: userId,
        name: name ?? this.name,
        color: color ?? this.color,
        icon: icon ?? this.icon,
        goal: goal ?? this.goal,
        paused: paused ?? this.paused,
        createdAt: createdAt,
        position: position,
      );
}

class Achievement {
  final String title;
  final String description;
  final IconData icon;
  final int value;
  final int target;

  const Achievement({
    required this.title,
    required this.description,
    required this.icon,
    required this.value,
    required this.target,
  });

  bool get unlocked => value >= target;
  double get progress => target == 0 ? 1.0 : (value / target).clamp(0.0, 1.0).toDouble();
}

enum ClickResult { ignored, none, goalReached, milestone }
