import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';
import 'package:habitflow/data/models.dart';
import 'package:habitflow/logic/app_state.dart';

Future<void> showHabitEditor(BuildContext context, {Habit? habit}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => HabitEditor(habit: habit),
  );
}

class HabitEditor extends StatefulWidget {
  final Habit? habit;
  const HabitEditor({super.key, this.habit});

  @override
  State<HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends State<HabitEditor> {
  late final TextEditingController _name = TextEditingController(text: widget.habit?.name ?? '');
  late int _color = widget.habit?.color ?? kHabitColors[1].value;
  late int _icon = widget.habit?.icon ?? 0;
  late int _goal = widget.habit?.goal ?? 5;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final s = context.read<AppState>();
    final err = widget.habit == null
        ? await s.addHabit(name: _name.text, color: _color, icon: _icon, goal: _goal)
        : await s.updateHabit(widget.habit!, name: _name.text, color: _color, icon: _icon, goal: _goal);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(_color);
    final editing = widget.habit != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(editing ? 'Edit habit' : 'New habit',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          TextField(
            controller: _name,
            maxLength: 30,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Habit name',
              hintText: 'e.g. Reading Books',
              counterText: '',
              prefixIcon: Icon(kHabitIcons[_icon], color: color),
            ),
          ),
          const SizedBox(height: 18),
          Text('Daily goal', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            IconButton.filledTonal(
              onPressed: _goal > 1 ? () => setState(() => _goal--) : null,
              icon: const Icon(Icons.remove_rounded),
            ),
            Expanded(
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text('$_goal', key: ValueKey(_goal),
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: color)),
                ),
              ),
            ),
            IconButton.filledTonal(
              onPressed: _goal < 999 ? () => setState(() => _goal++) : null,
              icon: const Icon(Icons.add_rounded),
            ),
          ]),
          Center(
            child: Text('counts per day to complete the habit',
                style: TextStyle(color: theme.colorScheme.onSurface.withAlpha(150), fontSize: 12)),
          ),
          const SizedBox(height: 18),
          Text('Color', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(spacing: 12, runSpacing: 12, children: [
            for (final c in kHabitColors)
              GestureDetector(
                onTap: () => setState(() => _color = c.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: _color == c.value ? theme.colorScheme.onSurface : Colors.transparent, width: 3),
                  ),
                  child: _color == c.value ? const Icon(Icons.check_rounded, color: Colors.white) : null,
                ),
              ),
          ]),
          const SizedBox(height: 18),
          Text('Icon', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (var i = 0; i < kHabitIcons.length; i++)
              GestureDetector(
                onTap: () => setState(() => _icon = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _icon == i ? alpha(color, 0.18) : theme.colorScheme.onSurface.withAlpha(14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _icon == i ? color : Colors.transparent, width: 2),
                  ),
                  child: Icon(kHabitIcons[i], color: _icon == i ? color : theme.colorScheme.onSurface.withAlpha(150)),
                ),
              ),
          ]),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            child: _error == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(_error!, style: const TextStyle(color: Color(0xFFE5484D), fontWeight: FontWeight.w600)),
                  ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(editing ? 'Save changes' : 'Create habit'),
          ),
        ]),
      ),
    );
  }
}
