import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';
import 'package:habitflow/logic/app_state.dart';
import 'package:habitflow/ui/widgets.dart';

/// Shown after login when the user has no habits yet: choose 1, 2 or 3 habits.
class HabitSetupScreen extends StatefulWidget {
  const HabitSetupScreen({super.key});

  @override
  State<HabitSetupScreen> createState() => _HabitSetupScreenState();
}

class _HabitSetupScreenState extends State<HabitSetupScreen> {
  static const _suggestions = [
    ('Reading Books', 0),
    ('Daily Exercise', 1),
    ('Learning Programming', 2),
    ('Drinking Water', 3),
    ('Praying', 4),
    ('Walking', 5),
  ];

  int _count = 1;
  bool _busy = false;
  String? _error;
  final _ctrls = List.generate(kMaxActiveHabits, (_) => TextEditingController());

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _useSuggestion(String name) {
    for (var i = 0; i < _count; i++) {
      if (_ctrls[i].text.trim().isEmpty) {
        setState(() => _ctrls[i].text = name);
        return;
      }
    }
    setState(() => _ctrls[_count - 1].text = name);
  }

  Future<void> _create() async {
    final names = [for (var i = 0; i < _count; i++) _ctrls[i].text.trim()];
    if (names.any((n) => n.isEmpty)) {
      setState(() => _error = 'Please name all $_count habit${_count > 1 ? 's' : ''}.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final s = context.read<AppState>();
    for (var i = 0; i < names.length; i++) {
      var icon = i;
      for (final sug in _suggestions) {
        if (sug.$1.toLowerCase() == names[i].toLowerCase()) icon = sug.$2;
      }
      final err = await s.addHabit(
        name: names[i],
        color: kHabitColors[(i + 1) % kHabitColors.length].value,
        icon: icon,
        goal: 5,
      );
      if (err != null) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = err;
        });
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => s.logout(),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Log out'),
              ),
            ),
            EntranceAnimation(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Hi ${s.userName} \uD83D\uDC4B',
                    style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text('How many habits would you like to track?',
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(color: theme.colorScheme.onSurface.withAlpha(170))),
              ]),
            ),
            const SizedBox(height: 24),
            EntranceAnimation(
              index: 1,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 1, label: Text('1 habit')),
                  ButtonSegment(value: 2, label: Text('2 habits')),
                  ButtonSegment(value: 3, label: Text('3 habits')),
                ],
                selected: {_count},
                onSelectionChanged: (v) => setState(() => _count = v.first),
              ),
            ),
            const SizedBox(height: 24),
            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              child: Column(children: [
                for (var i = 0; i < _count; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextField(
                      controller: _ctrls[i],
                      maxLength: 30,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: 'Habit ${i + 1}',
                        counterText: '',
                        prefixIcon: Icon(Icons.circle, size: 14, color: kHabitColors[(i + 1) % kHabitColors.length]),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 4),
            Text('Need ideas? Tap one:',
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurface.withAlpha(150))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final sug in _suggestions)
                ActionChip(
                  avatar: Icon(kHabitIcons[sug.$2], size: 18),
                  label: Text(sug.$1),
                  onPressed: () => _useSuggestion(sug.$1),
                ),
            ]),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Color(0xFFE5484D), fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _busy ? null : _create,
              child: _busy
                  ? const SizedBox(
                      width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : const Text('Start tracking'),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text('You can rename, pause or add habits later (max 3 active).',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withAlpha(140))),
            ),
          ]),
        ),
      ),
    );
  }
}
