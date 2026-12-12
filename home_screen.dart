import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';
import 'package:habitflow/logic/app_state.dart';
import 'package:habitflow/ui/habit_card.dart';
import 'package:habitflow/ui/widgets.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withAlpha(150);
    final active = s.activeHabits;
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Good morning' : (now.hour < 17 ? 'Good afternoon' : 'Good evening');
    final paused = s.habits.length - active.length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          EntranceAnimation(
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$greeting,', style: theme.textTheme.bodyLarge?.copyWith(color: muted)),
                  Text(s.userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Icon(Icons.calendar_today_rounded, size: 14, color: muted),
                    const SizedBox(width: 6),
                    Text(longDate(now), style: TextStyle(color: muted, fontWeight: FontWeight.w600)),
                  ]),
                ]),
              ),
              IconButton.filledTonal(
                tooltip: 'Statistics',
                onPressed: () => onNavigate(1),
                icon: const Icon(Icons.insights_rounded),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: 'Settings',
                onPressed: () => onNavigate(3),
                icon: const Icon(Icons.settings_rounded),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          EntranceAnimation(
            index: 1,
            child: SoftCard(
              gradient: kBrandGradient,
              padding: const EdgeInsets.all(22),
              child: Row(children: [
                ProgressRing(
                  progress: s.todayProgress,
                  size: 106,
                  stroke: 11,
                  color: Colors.white,
                  track: Colors.white24,
                  child: CountUpText(
                    value: (s.todayProgress * 100).round(),
                    suffix: '%',
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Today\u2019s progress',
                        style: TextStyle(color: Colors.white.withAlpha(200), fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('${s.todayTotal} ${s.todayTotal == 1 ? 'action' : 'actions'}',
                        style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                      '${active.length} active ${active.length == 1 ? 'habit' : 'habits'} \u2022 ${s.goalsDoneToday}/${active.length} goals done',
                      style: TextStyle(color: Colors.white.withAlpha(210), fontSize: 12.5),
                    ),
                    const SizedBox(height: 10),
                    Text(s.motivation,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5)),
                  ]),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          EntranceAnimation(
            index: 2,
            child: SoftCard(
              padding: const EdgeInsets.all(18),
              child: Row(children: [
                const Icon(Icons.format_quote_rounded, color: kBrand, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(s.dailyQuote,
                      style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic, height: 1.4)),
                ),
              ]),
            ),
          ),
          if (active.isNotEmpty) ...[
            const SectionTitle('Streaks'),
            EntranceAnimation(
              index: 3,
              child: SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Column(children: [
                  for (final h in active)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(children: [
                        Icon(kHabitIcons[h.icon % kHabitIcons.length], color: Color(h.color), size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text(h.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700))),
                        const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF8A3D), size: 20),
                        const SizedBox(width: 4),
                        Text('${s.currentStreak(h)}d', style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(width: 14),
                        const Icon(Icons.emoji_events_rounded, color: Color(0xFFF9A825), size: 18),
                        const SizedBox(width: 4),
                        Text('${s.bestStreak(h)}d', style: TextStyle(color: muted, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                ]),
              ),
            ),
          ],
          SectionTitle('Your habits', trailing: paused > 0 ? Text('$paused paused', style: TextStyle(color: muted)) : null),
          if (active.isEmpty)
            SoftCard(
              child: Column(children: [
                const Icon(Icons.pause_circle_rounded, size: 48, color: kBrand),
                const SizedBox(height: 10),
                const Text('All habits are paused', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 6),
                Text('Resume or add a habit to start counting again.', style: TextStyle(color: muted)),
                const SizedBox(height: 14),
                FilledButton(onPressed: () => onNavigate(2), child: const Text('Manage habits')),
              ]),
            )
          else
            for (var i = 0; i < active.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: EntranceAnimation(
                  key: ValueKey('card-${active[i].id}'),
                  index: i + 3,
                  child: HabitCard(habit: active[i]),
                ),
              ),
        ],
      ),
    );
  }
}
