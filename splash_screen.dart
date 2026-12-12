import 'package:flutter/material.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/core/utils.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: kBrandGradient),
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutBack,
            builder: (context, v, child) => Opacity(
              opacity: clamp01(v),
              child: Transform.scale(scale: 0.6 + 0.4 * v, child: child),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(40),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withAlpha(90), width: 2),
                ),
                child: const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 58),
              ),
              const SizedBox(height: 22),
              const Text('HabitFlow',
                  style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
              const SizedBox(height: 6),
              Text('Build consistency. One tap at a time.',
                  style: TextStyle(color: Colors.white.withAlpha(200), fontSize: 15)),
              const SizedBox(height: 44),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
