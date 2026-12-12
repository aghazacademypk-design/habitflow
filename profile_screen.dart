import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';
import 'package:habitflow/data/models.dart';
import 'package:habitflow/logic/app_state.dart';
import 'package:habitflow/ui/widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _backup(BuildContext context) async {
    final json = context.read<AppState>().exportBackup();
    await Clipboard.setData(ClipboardData(text: json));
    if (context.mounted) {
      _snack(context, 'Backup copied to clipboard. Paste it into a note or message to keep it safe.');
    }
  }

  Future<void> _restore(BuildContext context) async {
    final s = context.read<AppState>();
    final controller = TextEditingController();
    String? error;
    var busy = false;
    final done = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Restore backup'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Paste a HabitFlow backup below. This REPLACES all your current habits and history.'),
              const SizedBox(height: 12),
              TextField(controller: controller, maxLines: 5, minLines: 3, decoration: const InputDecoration(hintText: '{"app":"HabitFlow", ...}')),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () async {
                    final data = await Clipboard.getData('text/plain');
                    if (data?.text != null) setLocal(() => controller.text = data!.text!);
                  },
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  label: const Text('Paste'),
                ),
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: Color(0xFFE5484D), fontWeight: FontWeight.w600)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: busy
                  ? null
                  : () async {
                      setLocal(() {
                        busy = true;
                        error = null;
                      });
                      final err = await s.restoreBackup(controller.text);
                      if (err == null) {
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } else {
                        setLocal(() {
                          busy = false;
                          error = err;
                        });
                      }
                    },
              child: const Text('Restore'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (done == true && context.mounted) _snack(context, 'Backup restored successfully.');
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await confirmDialog(context,
        title: 'Log out?', message: 'Your data stays safely on this device.', confirmLabel: 'Log out');
    if (ok && context.mounted) await context.read<AppState>().logout();
  }

  void _showBadge(BuildContext context, Achievement a) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: Icon(a.icon, size: 44, color: a.unlocked ? kBrand : Colors.grey),
        title: Text(a.title, textAlign: TextAlign.center),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(a.description, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: a.progress, minHeight: 9, color: kBrand, backgroundColor: alpha(kBrand, 0.15)),
          ),
          const SizedBox(height: 6),
          Text(a.unlocked ? 'Unlocked \uD83C\uDF89' : '${a.value} / ${a.target}'),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withAlpha(150);
    final badges = s.achievements;
    final unlocked = badges.where((b) => b.unlocked).length;
    final since = s.user == null
        ? ''
        : 'Member since ${kMonthsLong[s.user!.createdAt.month - 1]} ${s.user!.createdAt.year}';

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          EntranceAnimation(
            child: Column(children: [
              Container(
                width: 92,
                height: 92,
                alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: kBrandGradient),
                child: Text(s.userName.isEmpty ? '?' : s.userName[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 12),
              Text(s.userName, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
              Text(since, style: TextStyle(color: muted)),
            ]),
          ),
          const SectionTitle('Appearance'),
          EntranceAnimation(
            index: 1,
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_rounded), label: Text('Auto')),
                ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_rounded), label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_rounded), label: Text('Dark')),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => s.setThemeMode(v.first),
            ),
          ),
          SectionTitle('Achievements', trailing: Text('$unlocked / ${badges.length}', style: TextStyle(color: muted, fontWeight: FontWeight.w700))),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.82,
            children: [
              for (var i = 0; i < badges.length; i++)
                EntranceAnimation(
                  index: i ~/ 3,
                  child: PressableScale(
                    onTap: () => _showBadge(context, badges[i]),
                    child: _BadgeTile(badge: badges[i]),
                  ),
                ),
            ],
          ),
          const SectionTitle('Data'),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.backup_rounded, color: kBrand),
                title: const Text('Back up data', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Copy all habits and history to the clipboard'),
                onTap: () => _backup(context),
              ),
              ListTile(
                leading: const Icon(Icons.restore_rounded, color: kBrand),
                title: const Text('Restore from backup', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Paste a backup to replace your current data'),
                onTap: () => _restore(context),
              ),
            ]),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _logout(context),
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFE5484D)),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log out'),
          ),
          const SizedBox(height: 18),
          Center(child: Text('HabitFlow 1.0.0 \u2022 works fully offline', style: TextStyle(fontSize: 12, color: muted))),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final Achievement badge;
  const _BadgeTile({required this.badge});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = badge.unlocked;
    return SoftCard(
      padding: const EdgeInsets.all(10),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        ProgressRing(
          progress: badge.progress,
          size: 56,
          stroke: 5,
          color: on ? const Color(0xFFF9A825) : kBrand,
          child: Icon(on ? badge.icon : Icons.lock_rounded,
              size: 24, color: on ? const Color(0xFFF9A825) : theme.colorScheme.onSurface.withAlpha(110)),
        ),
        const SizedBox(height: 8),
        Text(badge.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: on ? theme.colorScheme.onSurface : theme.colorScheme.onSurface.withAlpha(130))),
      ]),
    );
  }
}
