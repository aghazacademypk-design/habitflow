import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';

Color cardColorOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? kDarkCard : kLightCard;

class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;

  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.gradient});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? cardColorOf(context) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: dark
            ? null
            : [BoxShadow(color: alpha(kBrand, 0.10), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
        child: Row(children: [
          Expanded(
              child: Text(text,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Fades and slides its child up when first built.
class EntranceAnimation extends StatelessWidget {
  final int index;
  final Widget child;
  const EntranceAnimation({super.key, this.index = 0, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + index * 110),
      curve: Curves.easeOutCubic,
      builder: (context, v, c) => Opacity(
        opacity: clamp01(v),
        child: Transform.translate(offset: Offset(0, (1 - v) * 28), child: c),
      ),
      child: child,
    );
  }
}

class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const PressableScale({super.key, required this.child, this.onTap, this.scale = 0.96});

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Big number that "rolls" whenever its value changes.
class AnimatedCounter extends StatelessWidget {
  final int value;
  final TextStyle style;
  const AnimatedCounter({super.key, required this.value, required this.style});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutBack,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.centerLeft,
          children: [...previous, if (current != null) current],
        ),
        transitionBuilder: (child, anim) {
          final slide = Tween<Offset>(begin: const Offset(0, 0.55), end: Offset.zero).animate(anim);
          return FadeTransition(
            opacity: anim,
            child: SlideTransition(position: slide, child: ScaleTransition(scale: anim, child: child)),
          );
        },
        child: Text('$value', key: ValueKey<int>(value), style: style),
      ),
    );
  }
}

/// Number that counts up from zero (and between changes).
class CountUpText extends StatelessWidget {
  final int value;
  final String suffix;
  final TextStyle? style;
  const CountUpText({super.key, required this.value, this.suffix = '', this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}$suffix', style: style),
    );
  }
}

class ProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double stroke;
  final Color color;
  final Color? track;
  final Widget? child;

  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 100,
    this.stroke = 10,
    required this.color,
    this.track,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamp01(progress)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(v, color, track ?? alpha(color, 0.18), stroke),
          ),
          if (child != null) child!,
        ]),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color track;
  final double stroke;
  _RingPainter(this.value, this.color, this.track, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * pi, false, base..color = track);
    if (value > 0) {
      canvas.drawArc(rect, -pi / 2, 2 * pi * value, false, base..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track || old.stroke != stroke;
}

/// The big circular "+1" button with press scale and a ripple ring.
class ActionButton extends StatefulWidget {
  final Color color;
  final VoidCallback onTap;
  final double size;
  final IconData icon;

  const ActionButton({
    super.key,
    required this.color,
    required this.onTap,
    this.size = 84,
    this.icon = Icons.add_rounded,
  });

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> with SingleTickerProviderStateMixin {
  late final AnimationController _ripple =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  bool _down = false;

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = widget.size * 1.45;
    return SizedBox(
      width: box,
      height: box,
      child: Stack(alignment: Alignment.center, children: [
        AnimatedBuilder(
          animation: _ripple,
          builder: (context, _) => CustomPaint(
            size: Size.square(box),
            painter: _RipplePainter(_ripple.value, widget.color, widget.size / 2, box / 2),
          ),
        ),
        GestureDetector(
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          onTap: () {
            HapticFeedback.mediumImpact();
            _ripple.forward(from: 0);
            widget.onTap();
          },
          child: AnimatedScale(
            scale: _down ? 0.86 : 1,
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOut,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [widget.color, Color.lerp(widget.color, Colors.black, 0.28)!],
                ),
                boxShadow: [
                  BoxShadow(color: alpha(widget.color, 0.45), blurRadius: 20, offset: const Offset(0, 9)),
                ],
              ),
              child: Icon(widget.icon, color: Colors.white, size: widget.size * 0.5),
            ),
          ),
        ),
      ]),
    );
  }
}

class _RipplePainter extends CustomPainter {
  final double t;
  final Color color;
  final double minR;
  final double maxR;
  _RipplePainter(this.t, this.color, this.minR, this.maxR);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final r = minR + (maxR - minR) * Curves.easeOut.transform(t);
    canvas.drawCircle(
      size.center(Offset.zero),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * (1 - t) + 1
        ..color = alpha(color, 0.55 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t;
}

/// Animated vertical bar chart.
class ValueBarChart extends StatelessWidget {
  final List<String> labels;
  final List<int> values;
  final Color color;
  final double barHeight;

  const ValueBarChart({
    super.key,
    required this.labels,
    required this.values,
    required this.color,
    this.barHeight = 120,
  });

  @override
  Widget build(BuildContext context) {
    final maxV = max(1, values.fold<int>(0, max));
    final muted = Theme.of(context).colorScheme.onSurface.withAlpha(150);
    return SizedBox(
      height: barHeight + 46,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(values[i] > 0 ? '${values[i]}' : '',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: muted)),
                const SizedBox(height: 4),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: values[i] / maxV),
                  duration: Duration(milliseconds: 600 + i * 50),
                  curve: Curves.easeOutCubic,
                  builder: (context, f, _) => Container(
                    height: max(5.0, f * barHeight),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(3)),
                      gradient: values[i] == 0
                          ? null
                          : LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [color, alpha(color, i == values.length - 1 ? 0.85 : 0.5)],
                            ),
                      color: values[i] == 0 ? alpha(color, 0.18) : null,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(labels[i], style: TextStyle(fontSize: 11, color: muted), maxLines: 1),
              ]),
            ),
        ],
      ),
    );
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(100, 44),
            backgroundColor: danger ? const Color(0xFFE5484D) : null,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

// ------------------------------------------------------------------ confetti

void showCelebration(BuildContext context,
    {required Color color, required String title, String? subtitle}) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Celebration(
      color: color,
      title: title,
      subtitle: subtitle,
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _Particle {
  final double angle, speed, w, h, rot, spin;
  final Color color;
  _Particle(this.angle, this.speed, this.w, this.h, this.rot, this.spin, this.color);
}

class _Celebration extends StatefulWidget {
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onDone;
  const _Celebration({required this.color, required this.title, this.subtitle, required this.onDone});

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<_Particle> _ps;

  @override
  void initState() {
    super.initState();
    final r = Random();
    final palette = [widget.color, ...kHabitColors];
    _ps = List.generate(
      70,
      (_) => _Particle(
        -pi * (0.08 + r.nextDouble() * 0.84),
        350 + r.nextDouble() * 650,
        6 + r.nextDouble() * 6,
        9 + r.nextDouble() * 8,
        r.nextDouble() * pi,
        (r.nextDouble() - 0.5) * 14,
        palette[r.nextInt(palette.length)],
      ),
    );
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
    _c.forward().whenComplete(widget.onDone);
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Positioned.fill(
      child: IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              final scale = Curves.elasticOut.transform(clamp01(t / 0.35));
              final opacity = t < 0.75 ? 1.0 : clamp01(1 - (t - 0.75) / 0.25);
              return Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _ConfettiPainter(t, _ps))),
                Center(
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: scale,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                        decoration: BoxDecoration(
                          color: cardColorOf(context),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [BoxShadow(color: alpha(widget.color, 0.4), blurRadius: 40)],
                        ),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.emoji_events_rounded, size: 56, color: widget.color),
                          const SizedBox(height: 8),
                          Text(widget.title,
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onSurface)),
                          if (widget.subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(widget.subtitle!,
                                style: TextStyle(
                                    fontSize: 14, color: theme.colorScheme.onSurface.withAlpha(170))),
                          ],
                        ]),
                      ),
                    ),
                  ),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final List<_Particle> ps;
  _ConfettiPainter(this.t, this.ps);

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.42);
    final paint = Paint();
    final fade = t < 0.65 ? 1.0 : clamp01((1 - t) / 0.35);
    for (final p in ps) {
      final x = origin.dx + cos(p.angle) * p.speed * t;
      final y = origin.dy + sin(p.angle) * p.speed * t + 900 * t * t;
      paint.color = alpha(p.color, fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rot + p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.w, height: p.h), const Radius.circular(2)),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
