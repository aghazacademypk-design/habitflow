import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/logic/app_state.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  static const _pages = [
    (Icons.touch_app_rounded, 'Tap to count', 'Pick up to three habits and add one to the counter every time you do them. Simple and satisfying.', Color(0xFF6C5CE7)),
    (Icons.local_fire_department_rounded, 'Build your streak', 'Reach your daily goal and keep the chain going. Every day is saved forever, so you can watch yourself grow.', Color(0xFFFF8A3D)),
    (Icons.insights_rounded, 'See your progress', 'Beautiful charts, a history calendar and achievement badges keep you motivated. Works fully offline.', Color(0xFF00B894)),
  ];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = _index == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.read<AppState>().completeOnboarding(),
              child: const Text('Skip'),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) {
                final (icon, title, text, color) = _pages[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    TweenAnimationBuilder<double>(
                      key: ValueKey(i),
                      tween: Tween<double>(begin: 0.7, end: 1),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.elasticOut,
                      builder: (context, v, child) => Transform.scale(scale: v, child: child),
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [color, Color.lerp(color, Colors.black, 0.3)!]),
                          boxShadow: [BoxShadow(color: color.withAlpha(100), blurRadius: 40, offset: const Offset(0, 16))],
                        ),
                        child: Icon(icon, color: Colors.white, size: 88),
                      ),
                    ),
                    const SizedBox(height: 48),
                    Text(title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 14),
                    Text(text,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                            height: 1.5, color: theme.colorScheme.onSurface.withAlpha(165))),
                  ]),
                );
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _pages.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == _index ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _index ? kBrand : kBrand.withAlpha(60),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 28),
            child: FilledButton(
              onPressed: () {
                if (last) {
                  context.read<AppState>().completeOnboarding();
                } else {
                  _page.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
                }
              },
              child: Text(last ? 'Get started' : 'Next'),
            ),
          ),
        ]),
      ),
    );
  }
}
