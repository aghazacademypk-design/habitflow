import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';
import 'package:habitflow/data/database.dart';
import 'package:habitflow/data/models.dart';

class AppState extends ChangeNotifier {
  final AppDatabase _db = AppDatabase.instance;
  SharedPreferences? _prefs;

  bool ready = false;
  String? initError;
  bool seenOnboarding = false;
  ThemeMode themeMode = ThemeMode.system;

  AppUser? user;
  List<Habit> habits = [];
  Map<int, Map<String, int>> logs = {};

  final Map<int, DateTime> _lastTap = {};
  Timer? _ticker;
  String _today = dayKey(DateTime.now());

  String get userName => user?.name ?? '';

  // ------------------------------------------------------------------ boot

  Future<void> init() async {
    final started = DateTime.now();
    try {
      _prefs = await SharedPreferences.getInstance();
      seenOnboarding = _prefs!.getBool('onboarded') ?? false;
      final t = _prefs!.getInt('theme') ?? 0;
      themeMode = ThemeMode.values[t.clamp(0, 2).toInt()];
      final uid = _prefs!.getInt('session_user');
      if (uid != null) {
        final u = await _db.userById(uid);
        if (u != null) {
          user = u;
          await _loadData();
        } else {
          await _prefs!.remove('session_user');
        }
      }
    } catch (e) {
      initError = 'Could not open the local database: $e';
      debugPrint(initError);
    }
    final elapsed = DateTime.now().difference(started);
    if (elapsed < const Duration(milliseconds: 1500)) {
      await Future.delayed(const Duration(milliseconds: 1500) - elapsed);
    }
    ready = true;
    // Detects midnight so the UI flips to a fresh daily count automatically.
    _ticker = Timer.periodic(const Duration(seconds: 20), (_) {
      final t = dayKey(DateTime.now());
      if (t != _today) {
        _today = t;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    habits = await _db.habits(user!.id);
    logs = await _db.allLogs(user!.id);
  }

  Future<void> completeOnboarding() async {
    seenOnboarding = true;
    await _prefs?.setBool('onboarded', true);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode = m;
    await _prefs?.setInt('theme', m.index);
    notifyListeners();
  }

  // ------------------------------------------------------------------ auth

  Future<String?> signUp(String name, String password) async {
    name = name.trim();
    if (name.length < 2) return 'Name must be at least 2 characters.';
    if (name.length > 24) return 'Name must be at most 24 characters.';
    if (password.length < 6) return 'Password must be at least 6 characters.';
    try {
      if (await _db.userRowByName(name) != null) return 'That name is already taken.';
      final salt = randomSalt();
      final hash = hashPassword(password, salt);
      final u = await _db.createUser(name, salt, hash);
      await _startSession(u);
      return null;
    } catch (e) {
      debugPrint('signUp error: $e');
      return 'Could not create the account. Please try again.';
    }
  }

  Future<String?> login(String name, String password) async {
    try {
      final row = await _db.userRowByName(name.trim());
      const bad = 'Incorrect name or password.';
      if (row == null) return bad;
      final computed = hashPassword(password, row['salt'] as String);
      if (!constantTimeEquals(computed, row['hash'] as String)) return bad;
      await _startSession(AppUser.fromMap(row));
      return null;
    } catch (e) {
      debugPrint('login error: $e');
      return 'Could not log in. Please try again.';
    }
  }

  Future<void> _startSession(AppUser u) async {
    user = u;
    await _prefs?.setInt('session_user', u.id);
    await _loadData();
    notifyListeners();
  }

  Future<void> logout() async {
    await _prefs?.remove('session_user');
    user = null;
    habits = [];
    logs = {};
    _lastTap.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------- habits

  List<Habit> get activeHabits => habits.where((h) => !h.paused).toList();
  int get activeCount => habits.where((h) => !h.paused).length;
  bool get canAddHabit => habits.length < kMaxTotalHabits && activeCount < kMaxActiveHabits;

  Habit? habitById(int id) {
    for (final h in habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  String? _validateName(String raw, {int? exceptId}) {
    final n = raw.trim();
    if (n.isEmpty) return 'Please enter a habit name.';
    if (n.length > 30) return 'Habit name is too long (max 30 characters).';
    if (habits.any((h) => h.id != exceptId && h.name.toLowerCase() == n.toLowerCase())) {
      return 'You already have a habit with that name.';
    }
    return null;
  }

  Future<String?> addHabit({
    required String name,
    required int color,
    required int icon,
    required int goal,
  }) async {
    final err = _validateName(name);
    if (err != null) return err;
    if (habits.length >= kMaxTotalHabits) return 'You have reached the maximum number of habits.';
    if (activeCount >= kMaxActiveHabits) {
      return 'You can track at most $kMaxActiveHabits active habits. Pause or delete one first.';
    }
    try {
      await _db.insertHabit(
        user!.id,
        name: name.trim(),
        color: color,
        icon: icon,
        goal: goal.clamp(1, 999).toInt(),
        position: habits.length,
      );
      habits = await _db.habits(user!.id);
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('addHabit error: $e');
      return 'Could not save the habit.';
    }
  }

  Future<String?> updateHabit(Habit h,
      {required String name, required int color, required int icon, required int goal}) async {
    final err = _validateName(name, exceptId: h.id);
    if (err != null) return err;
    try {
      await _db.updateHabit(h.copyWith(
          name: name.trim(), color: color, icon: icon, goal: goal.clamp(1, 999).toInt()));
      habits = await _db.habits(user!.id);
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('updateHabit error: $e');
      return 'Could not update the habit.';
    }
  }

  Future<String?> togglePause(Habit h) async {
    if (h.paused && activeCount >= kMaxActiveHabits) {
      return 'You already have $kMaxActiveHabits active habits. Pause another one first.';
    }
    try {
      await _db.updateHabit(h.copyWith(paused: !h.paused));
      habits = await _db.habits(user!.id);
      notifyListeners();
      return null;
    } catch (e) {
      return 'Could not update the habit.';
    }
  }

  Future<void> deleteHabit(Habit h) async {
    await _db.deleteHabit(user!.id, h.id);
    logs.remove(h.id);
    habits = await _db.habits(user!.id);
    notifyListeners();
  }

  // -------------------------------------------------------------- counting

  int countOn(int habitId, String day) => logs[habitId]?[day] ?? 0;
  int todayCount(int habitId) => countOn(habitId, dayKey(DateTime.now()));
  int total(int habitId) => (logs[habitId]?.values ?? const <int>[]).fold<int>(0, (a, b) => a + b);

  /// Adds exactly one to today's count. Taps closer than 350 ms are ignored
  /// to prevent accidental double clicks.
  ClickResult increment(Habit h) {
    final now = DateTime.now();
    final last = _lastTap[h.id];
    if (last != null && now.difference(last) < const Duration(milliseconds: 350)) {
      return ClickResult.ignored;
    }
    _lastTap[h.id] = now;
    final key = dayKey(now);
    final m = logs.putIfAbsent(h.id, () => {});
    final before = m[key] ?? 0;
    final after = before + 1;
    m[key] = after;
    notifyListeners();
    _persist(h.id, key, after, before);
    if (after == h.goal) return ClickResult.goalReached;
    const marks = [10, 50, 100, 250, 500, 1000, 5000];
    if (marks.contains(total(h.id))) return ClickResult.milestone;
    return ClickResult.none;
  }

  /// Removes the most recent click of today (if any).
  bool undo(Habit h) {
    final key = dayKey(DateTime.now());
    final m = logs.putIfAbsent(h.id, () => {});
    final before = m[key] ?? 0;
    if (before <= 0) return false;
    m[key] = before - 1;
    notifyListeners();
    _persist(h.id, key, before - 1, before);
    return true;
  }

  void resetToday(Habit h) {
    final key = dayKey(DateTime.now());
    final m = logs.putIfAbsent(h.id, () => {});
    final before = m[key] ?? 0;
    if (before == 0) return;
    m[key] = 0;
    notifyListeners();
    _persist(h.id, key, 0, before);
  }

  Future<void> _persist(int habitId, String day, int value, int previous) async {
    try {
      await _db.setCount(user!.id, habitId, day, value);
    } catch (e) {
      debugPrint('persist error: $e');
      logs[habitId]?[day] = previous; // roll back so UI never shows unsaved data
      notifyListeners();
    }
  }

  // ------------------------------------------------------------ statistics

  int totalFor(List<Habit> hs) => hs.fold<int>(0, (a, h) => a + total(h.id));
  int get totalAll => totalFor(habits);

  int currentStreak(Habit h) {
    final m = logs[h.id] ?? const <String, int>{};
    var d = dateOnly(DateTime.now());
    // Today still in progress doesn't break the streak.
    if ((m[dayKey(d)] ?? 0) < h.goal) d = DateTime(d.year, d.month, d.day - 1);
    var s = 0;
    while ((m[dayKey(d)] ?? 0) >= h.goal) {
      s++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return s;
  }

  int bestStreak(Habit h) {
    final days = (logs[h.id] ?? const <String, int>{})
        .entries
        .where((e) => e.value >= h.goal)
        .map((e) => e.key)
        .toList()
      ..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final k in days) {
      final p = k.split('-');
      final d = DateTime.utc(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
      run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return max(best, currentStreak(h));
  }

  int _sumOn(List<Habit> hs, String key) {
    var t = 0;
    for (final h in hs) {
      t += logs[h.id]?[key] ?? 0;
    }
    return t;
  }

  int dayTotal(List<Habit> hs, String key) => _sumOn(hs, key);

  /// Counts per day for the last [days] days (oldest first).
  List<int> dailySeries(List<Habit> hs, int days) =>
      [for (var i = days - 1; i >= 0; i--) _sumOn(hs, dayKey(daysAgo(i)))];

  /// Rolling 7-day totals for the last [weeks] weeks (oldest first).
  List<int> weeklySeries(List<Habit> hs, int weeks) => [
        for (var w = weeks - 1; w >= 0; w--)
          [for (var i = w * 7; i <= w * 7 + 6; i++) _sumOn(hs, dayKey(daysAgo(i)))]
              .fold<int>(0, (a, b) => a + b)
      ];

  /// Calendar-month totals for the last [months] months (oldest first).
  List<int> monthlySeries(List<Habit> hs, int months) {
    final now = DateTime.now();
    return [
      for (var i = months - 1; i >= 0; i--)
        () {
          final prefix = monthPrefix(DateTime(now.year, now.month - i, 1));
          var t = 0;
          for (final h in hs) {
            (logs[h.id] ?? const <String, int>{}).forEach((k, v) {
              if (k.startsWith(prefix)) t += v;
            });
          }
          return t;
        }()
    ];
  }

  /// Share of habit-days in the last [window] days where the goal was met.
  double consistency(List<Habit> hs, {int window = 30}) {
    var met = 0, possible = 0;
    final today = dateOnly(DateTime.now());
    for (final h in hs) {
      final age = (today.difference(dateOnly(h.createdAt)).inHours / 24).round() + 1;
      final w = min(window, max(1, age));
      possible += w;
      for (var i = 0; i < w; i++) {
        if ((logs[h.id]?[dayKey(daysAgo(i))] ?? 0) >= h.goal) met++;
      }
    }
    return possible == 0 ? 0.0 : met / possible;
  }

  int goalDays(List<Habit> hs) {
    var n = 0;
    for (final h in hs) {
      for (final v in (logs[h.id] ?? const <String, int>{}).values) {
        if (v >= h.goal) n++;
      }
    }
    return n;
  }

  // ---------------------------------------------------------- dashboard

  int get todayTotal => activeHabits.fold<int>(0, (a, h) => a + todayCount(h.id));
  int get goalsDoneToday => activeHabits.where((h) => todayCount(h.id) >= h.goal).length;

  double get todayProgress {
    var done = 0, goal = 0;
    for (final h in activeHabits) {
      goal += h.goal;
      done += min(todayCount(h.id), h.goal);
    }
    return goal == 0 ? 0.0 : done / goal;
  }

  String get motivation {
    final p = todayProgress;
    if (activeHabits.isNotEmpty && p >= 1) return 'Everything done today \u2013 you are on fire! \uD83D\uDD25';
    if (p >= 0.5) return 'More than halfway there. Keep going!';
    if (todayTotal > 0) return 'Great start \u2013 every tap counts.';
    return 'A fresh day. Tap a button to begin!';
  }

  String get dailyQuote {
    final now = DateTime.now();
    final doy = now.difference(DateTime(now.year, 1, 1)).inDays;
    return kQuotes[doy % kQuotes.length];
  }

  // -------------------------------------------------------- achievements

  List<Achievement> get achievements {
    final clicks = totalAll;
    final best = habits.isEmpty ? 0 : habits.map(bestStreak).reduce(max);
    final goals = goalDays(habits);
    return [
      Achievement(title: 'First Step', description: 'Record your first action.', icon: Icons.flag_rounded, value: clicks, target: 1),
      Achievement(title: 'Warming Up', description: 'Reach 10 total actions.', icon: Icons.whatshot_rounded, value: clicks, target: 10),
      Achievement(title: 'Century Club', description: 'Reach 100 total actions.', icon: Icons.military_tech_rounded, value: clicks, target: 100),
      Achievement(title: 'Unstoppable', description: 'Reach 500 total actions.', icon: Icons.rocket_launch_rounded, value: clicks, target: 500),
      Achievement(title: 'Goal Getter', description: 'Hit a daily goal for the first time.', icon: Icons.task_alt_rounded, value: goals, target: 1),
      Achievement(title: 'On a Roll', description: 'Reach a 3-day streak.', icon: Icons.trending_up_rounded, value: best, target: 3),
      Achievement(title: 'Week Warrior', description: 'Reach a 7-day streak.', icon: Icons.event_available_rounded, value: best, target: 7),
      Achievement(title: 'Month Master', description: 'Reach a 30-day streak.', icon: Icons.workspace_premium_rounded, value: best, target: 30),
      Achievement(title: 'Triple Threat', description: 'Track 3 habits at once.', icon: Icons.looks_3_rounded, value: activeCount, target: 3),
    ];
  }

  // ---------------------------------------------------------------- backup

  String exportBackup() {
    final data = {
      'app': 'HabitFlow',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'habits': [
        for (final h in habits)
          {
            'name': h.name,
            'color': h.color,
            'icon': h.icon,
            'goal': h.goal,
            'paused': h.paused,
            'createdAt': h.createdAt.toIso8601String(),
            'logs': logs[h.id] ?? <String, int>{},
          }
      ],
    };
    return jsonEncode(data);
  }

  /// Replaces the current user's habits and history with the backup content.
  Future<String?> restoreBackup(String text) async {
    const invalid = 'This is not a valid HabitFlow backup.';
    try {
      final decoded = jsonDecode(text.trim());
      if (decoded is! Map || decoded['app'] != 'HabitFlow' || decoded['habits'] is! List) {
        return invalid;
      }
      final dayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
      final list = <Map<String, Object?>>[];
      for (final raw in decoded['habits'] as List) {
        if (raw is! Map) return invalid;
        final name = (raw['name'] as String).trim();
        if (name.isEmpty || name.length > 30) return invalid;
        final logsIn = <String, int>{};
        (raw['logs'] as Map).forEach((k, v) {
          if (k is String && dayPattern.hasMatch(k) && v is num && v >= 0) logsIn[k] = v.toInt();
        });
        list.add({
          'name': name,
          'color': (raw['color'] as num).toInt(),
          'icon': (raw['icon'] as num).toInt().clamp(0, kHabitIcons.length - 1).toInt(),
          'goal': (raw['goal'] as num).toInt().clamp(1, 999).toInt(),
          'paused': raw['paused'] == true,
          'createdAt': (raw['createdAt'] as String?) ?? DateTime.now().toIso8601String(),
          'logs': logsIn,
        });
      }
      if (list.length > kMaxTotalHabits) return 'The backup contains too many habits.';
      if (list.where((h) => h['paused'] != true).length > kMaxActiveHabits) {
        return 'The backup contains more than $kMaxActiveHabits active habits.';
      }
      await _db.replaceAll(user!.id, list);
      await _loadData();
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('restore error: $e');
      return 'Could not read the backup. Make sure you pasted all of it.';
    }
  }
}
