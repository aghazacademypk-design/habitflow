import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';
import 'package:habitflow/data/models.dart';
import 'package:habitflow/logic/app_state.dart';
import 'package:habitflow/ui/widgets.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int? _selected; // null = all habits

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withAlpha(150);

    if (_selected != null && s.habitById(_selected!) == null) _selected = null;
    final selectedHabit = _selected == null ? null : s.habitById(_selected!);
    final hs = selectedHabit == null ? s.habits : [selectedHabit];
    final accent = selectedHabit == null ? kBrand : Color(selectedHabit.color);

    if (s.habits.isEmpty) {
      return const SafeArea(child: Center(child: Text('No habits yet.')));
    }

    final now = DateTime.now();
    final dailyLabels = [for (var i = 6; i >= 0; i--) kWeekdaysInitial[daysAgo(i).weekday - 1]];
    final weeklyLabels = [
      for (var w = 7; w >= 0; w--) '${daysAgo(w * 7 + 6).day}/${daysAgo(w * 7 + 6).month}'
    ];
    final monthlyLabels = [
      for (var i = 5; i >= 0; i--) kMonthsShort[DateTime(now.year, now.month - i, 1).month - 1]
    ];

    final bestCurrent = hs.isEmpty ? 0 : hs.map(s.currentStreak).reduce((a, b) => a > b ? a : b);
    final bestEver = hs.isEmpty ? 0 : hs.map(s.bestStreak).reduce((a, b) => a > b ? a : b);
    final todayAll = hs.fold<int>(0, (a, h) => a + s.todayCount(h.id));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          EntranceAnimation(
            child: Text('Statistics',
                style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              ChoiceChip(
                label: const Text('All habits'),
                selected: _selected == null,
                onSelected: (_) => setState(() => _selected = null),
              ),
              for (final h in s.habits) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  avatar: Icon(kHabitIcons[h.icon % kHabitIcons.length], size: 16, color: Color(h.color)),
                  label: Text(h.name),
                  selected: _selected == h.id,
                  onSelected: (_) => setState(() => _selected = h.id),
                ),
              ],
            ]),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.65,
            children: [
              _StatTile(icon: Icons.touch_app_rounded, label: 'Total actions', value: s.totalFor(hs), color: kBrand, index: 0),
              _StatTile(icon: Icons.today_rounded, label: 'Today', value: todayAll, color: const Color(0xFF0984E3), index: 1),
              _StatTile(icon: Icons.local_fire_department_rounded, label: 'Current streak', value: bestCurrent, suffix: ' d', color: const Color(0xFFFF8A3D), index: 2),
              _StatTile(icon: Icons.emoji_events_rounded, label: 'Longest streak', value: bestEver, suffix: ' d', color: const Color(0xFFF9A825), index: 3),
              _StatTile(icon: Icons.donut_large_rounded, label: 'Consistency (30d)', value: (s.consistency(hs) * 100).round(), suffix: '%', color: const Color(0xFF00B894), index: 4),
              _StatTile(icon: Icons.task_alt_rounded, label: 'Goals completed', value: s.goalDays(hs), suffix: ' days', color: const Color(0xFFE84393), index: 5),
            ],
          ),
          const SectionTitle('Daily activity \u2013 last 7 days'),
          SoftCard(child: ValueBarChart(labels: dailyLabels, values: s.dailySeries(hs, 7), color: accent)),
          const SectionTitle('Weekly progress \u2013 last 8 weeks'),
          SoftCard(child: ValueBarChart(labels: weeklyLabels, values: s.weeklySeries(hs, 8), color: accent)),
          const SectionTitle('Monthly progress \u2013 last 6 months'),
          SoftCard(child: ValueBarChart(labels: monthlyLabels, values: s.monthlySeries(hs, 6), color: accent)),
          const SectionTitle('Habit performance'),
          SoftCard(
            child: Column(children: [
              for (final h in s.habits)
                _PerformanceRow(habit: h, state: s, muted: muted, isLast: h == s.habits.last),
            ]),
          ),
          const SectionTitle('Activity calendar'),
          SoftCard(child: _ActivityCalendar(habits: hs)),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final String suffix;
  final Color color;
  final int index;
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.index,
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withAlpha(150);
    return EntranceAnimation(
      index: index,
      child: SoftCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Row(children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: CountUpText(
              value: value,
              suffix: suffix,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PerformanceRow extends StatelessWidget {
  final Habit habit;
  final AppState state;
  final Color muted;
  final bool isLast;
  const _PerformanceRow({required this.habit, required this.state, required this.muted, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final color = Color(habit.color);
    final c = state.consistency([habit]);
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
      child: Column(children: [
        Row(children: [
          Icon(kHabitIcons[habit.icon % kHabitIcons.length], color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(habit.name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800))),
          Text('${(c * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w900, color: color)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: c),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
                value: v, minHeight: 9, color: color, backgroundColor: alpha(color, 0.15)),
          ),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${state.total(habit.id)} total', style: TextStyle(fontSize: 12, color: muted)),
          Text('streak ${state.currentStreak(habit)}d \u2022 best ${state.bestStreak(habit)}d',
              style: TextStyle(fontSize: 12, color: muted)),
        ]),
      ]),
    );
  }
}

class _ActivityCalendar extends StatefulWidget {
  final List<Habit> habits;
  const _ActivityCalendar({required this.habits});

  @override
  State<_ActivityCalendar> createState() => _ActivityCalendarState();
}

class _ActivityCalendarState extends State<_ActivityCalendar> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withAlpha(150);
    final today = dateOnly(DateTime.now());
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = _month.weekday % 7; // Sunday-first grid
    final goalSum = widget.habits.fold<int>(0, (a, h) => a + h.goal);
    final canNext = _month.isBefore(DateTime(today.year, today.month));
    final emptyColor = theme.colorScheme.onSurface.withAlpha(16);

    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var d = 1; d <= daysInMonth; d++)
        () {
          final date = DateTime(_month.year, _month.month, d);
          final n = s.dayTotal(widget.habits, dayKey(date));
          final future = date.isAfter(today);
          final ratio = goalSum == 0 ? 0.0 : clamp01(n / goalSum);
          final strong = n > 0 && ratio > 0.55;
          return GestureDetector(
            onTap: future
                ? null
                : () {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                          duration: const Duration(seconds: 2),
                          content: Text('$d ${kMonthsLong[_month.month - 1]}: $n ${n == 1 ? 'action' : 'actions'}')));
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: n > 0 ? alpha(kBrand, 0.25 + 0.75 * ratio) : (future ? Colors.transparent : emptyColor),
                borderRadius: BorderRadius.circular(10),
                border: date == today ? Border.all(color: kBrand, width: 2) : null,
              ),
              child: Text('$d',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: strong ? Colors.white : (future ? muted.withAlpha(90) : theme.colorScheme.onSurface))),
            ),
          );
        }(),
    ];

    return Column(children: [
      Row(children: [
        IconButton(
          onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Center(
            child: Text('${kMonthsLong[_month.month - 1]} ${_month.year}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ),
        IconButton(
          onPressed: canNext ? () => setState(() => _month = DateTime(_month.year, _month.month + 1)) : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ]),
      const SizedBox(height: 4),
      Row(children: [
        for (final d in const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
          Expanded(child: Center(child: Text(d, style: TextStyle(fontSize: 12, color: muted, fontWeight: FontWeight.w700)))),
      ]),
      const SizedBox(height: 8),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        child: GridView.count(
          key: ValueKey(_month),
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: cells,
        ),
      ),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Text('Less ', style: TextStyle(fontSize: 11, color: muted)),
        for (final o in const [0.0, 0.3, 0.6, 1.0])
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
                color: o == 0.0 ? emptyColor : alpha(kBrand, 0.25 + 0.75 * o), borderRadius: BorderRadius.circular(4)),
          ),
        Text(' More', style: TextStyle(fontSize: 11, color: muted)),
      ]),
    ]);
  }
}
