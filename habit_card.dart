import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';
import 'package:habitflow/data/models.dart';
import 'package:habitflow/logic/app_state.dart';
import 'package:habitflow/ui/widgets.dart';

class HabitCard extends StatelessWidget {
  final Habit habit;
  const HabitCard({super.key, required this.habit});

  void _tap(BuildContext context) {
    final s = context.read<AppState>();
    final result = s.increment(habit);
    if (result == ClickResult.ignored) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      duration: const Duration(milliseconds: 2500),
      content: Text('${habit.name}  +1'),
      action: SnackBarAction(label: 'UNDO', onPressed: () => s.undo(habit)),
    ));

    final color = Color(habit.color);
    if (result == ClickResult.goalReached) {
      showCelebration(context, color: color, title: 'Daily goal reached!', subtitle: habit.name);
    } else if (result == ClickResult.milestone) {
      showCelebration(context,
          color: color, title: 'Milestone!', subtitle: '${s.total(habit.id)} total \u2022 ${habit.name}');
    }
  }

  Future<void> _menu(BuildContext context, String value) async {
    final s = context.read<AppState>();
    if (value == 'undo') {
      if (!s.undo(habit)) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Nothing to undo today.')));
      }
    } else if (value == 'reset') {
      final ok = await confirmDialog(
        context,
        title: 'Reset today\u2019s counter?',
        message: 'Today\u2019s count for \u201C${habit.name}\u201D will be set back to 0. Previous days are not affected.',
        confirmLabel: 'Reset',
        danger: true,
      );
      if (ok) s.resetToday(habit);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final theme = Theme.of(context);
    final color = Color(habit.color);
    final count = s.todayCount(habit.id);
    final progress = clamp01(count / habit.goal);
    final done = count >= habit.goal;
    final muted = theme.colorScheme.onSurface.withAlpha(150);

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 18),
      child: Column(children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: alpha(color, 0.15), borderRadius: BorderRadius.circular(14)),
            child: Icon(kHabitIcons[habit.icon % kHabitIcons.length], color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(habit.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: done
                ? Container(
                    key: const ValueKey('done'),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: alpha(color, 0.15), borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.check_circle_rounded, size: 15, color: color),
                      const SizedBox(width: 4),
                      Text('Goal met', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
                    ]),
                  )
                : const SizedBox.shrink(key: ValueKey('notdone')),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: muted),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (v) => _menu(context, v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'undo', child: ListTile(leading: Icon(Icons.undo_rounded), title: Text('Undo last click'), contentPadding: EdgeInsets.zero)),
              PopupMenuItem(value: 'reset', child: ListTile(leading: Icon(Icons.restart_alt_rounded), title: Text('Reset today'), contentPadding: EdgeInsets.zero)),
            ],
          ),
        ]),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AnimatedCounter(
                  value: count,
                  style: TextStyle(fontSize: 68, height: 1.05, fontWeight: FontWeight.w900, color: color),
                ),
                Text('of ${habit.goal} today', style: TextStyle(color: muted, fontWeight: FontWeight.w600)),
              ]),
            ),
            ActionButton(color: color, onTap: () => _tap(context)),
          ]),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 10,
                color: color,
                backgroundColor: alpha(color, 0.15),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _MiniStat(icon: Icons.all_inclusive_rounded, label: 'Total', value: '${s.total(habit.id)}', color: color),
            _MiniStat(icon: Icons.local_fire_department_rounded, label: 'Streak', value: '${s.currentStreak(habit)}d', color: const Color(0xFFFF8A3D)),
            _MiniStat(icon: Icons.emoji_events_rounded, label: 'Best', value: '${s.bestStreak(habit)}d', color: const Color(0xFFF9A825)),
          ]),
        ),
      ]),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _MiniStat({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withAlpha(150);
    return Row(children: [
      Icon(icon, size: 20, color: color),
      const SizedBox(width: 6),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        Text(label, style: TextStyle(fontSize: 11, color: muted)),
      ]),
    ]);
  }
}
