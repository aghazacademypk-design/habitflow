import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';
import 'package:habitflow/data/models.dart';
import 'package:habitflow/logic/app_state.dart';
import 'package:habitflow/ui/habit_editor.dart';
import 'package:habitflow/ui/widgets.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _togglePause(BuildContext context, Habit h) async {
    final err = await context.read<AppState>().togglePause(h);
    if (err != null && context.mounted) _snack(context, err);
  }

  Future<void> _delete(BuildContext context, Habit h) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete \u201C${h.name}\u201D?',
      message: 'This permanently removes the habit and all of its history. This cannot be undone.',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (ok && context.mounted) await context.read<AppState>().deleteHabit(h);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withAlpha(150);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          EntranceAnimation(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('My habits', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('${s.activeCount} of $kMaxActiveHabits active slots used',
                  style: TextStyle(color: muted, fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < s.habits.length; i++)
            Padding(
              key: ValueKey('habit-${s.habits[i].id}'),
              padding: const EdgeInsets.only(bottom: 14),
              child: EntranceAnimation(index: i, child: _HabitTile(habit: s.habits[i], state: s,
                onEdit: () => showHabitEditor(context, habit: s.habits[i]),
                onPause: () => _togglePause(context, s.habits[i]),
                onDelete: () => _delete(context, s.habits[i]),
              )),
            ),
          EntranceAnimation(
            index: s.habits.length,
            child: PressableScale(
              onTap: () {
                if (s.habits.length >= kMaxTotalHabits) {
                  _snack(context, 'You have reached the maximum of $kMaxTotalHabits habits.');
                } else if (s.activeCount >= kMaxActiveHabits) {
                  _snack(context, 'Maximum of $kMaxActiveHabits active habits. Pause or delete one first.');
                } else {
                  showHabitEditor(context);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: alpha(kBrand, s.canAddHabit ? 0.6 : 0.25), width: 2),
                  color: alpha(kBrand, 0.06),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.add_circle_rounded, color: s.canAddHabit ? kBrand : muted),
                  const SizedBox(width: 10),
                  Text('Add a new habit',
                      style: TextStyle(fontWeight: FontWeight.w800, color: s.canAddHabit ? kBrand : muted)),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitTile extends StatelessWidget {
  final Habit habit;
  final AppState state;
  final VoidCallback onEdit;
  final VoidCallback onPause;
  final VoidCallback onDelete;
  const _HabitTile({
    required this.habit,
    required this.state,
    required this.onEdit,
    required this.onPause,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(habit.color);
    final muted = theme.colorScheme.onSurface.withAlpha(150);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: habit.paused ? 0.65 : 1,
      child: SoftCard(
        padding: const EdgeInsets.fromLTRB(18, 16, 10, 12),
        child: Column(children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: alpha(color, 0.15), borderRadius: BorderRadius.circular(16)),
              child: Icon(kHabitIcons[habit.icon % kHabitIcons.length], color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(habit.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 2),
                Text('Goal ${habit.goal}/day \u2022 ${state.total(habit.id)} total',
                    style: TextStyle(color: muted, fontSize: 12.5)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: habit.paused ? muted.withAlpha(40) : alpha(const Color(0xFF00B894), 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(habit.paused ? 'Paused' : 'Active',
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: habit.paused ? muted : const Color(0xFF00B894))),
            ),
          ]),
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_rounded, size: 18), label: const Text('Edit')),
            TextButton.icon(
              onPressed: onPause,
              icon: Icon(habit.paused ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 20),
              label: Text(habit.paused ? 'Resume' : 'Pause'),
            ),
            TextButton.icon(
              onPressed: onDelete,
              style: TextButton.styleFrom(foregroundColor: const Color(0xFFE5484D)),
              icon: const Icon(Icons.delete_rounded, size: 18),
              label: const Text('Delete'),
            ),
          ]),
        ]),
      ),
    );
  }
}
