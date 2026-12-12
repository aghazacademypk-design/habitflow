import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/logic/app_state.dart';
import 'package:habitflow/ui/screens/auth_screen.dart';
import 'package:habitflow/ui/screens/onboarding_screen.dart';
import 'package:habitflow/ui/screens/setup_screen.dart';
import 'package:habitflow/ui/screens/shell_screen.dart';
import 'package:habitflow/ui/screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: const HabitFlowApp(),
    ),
  );
}

class HabitFlowApp extends StatelessWidget {
  const HabitFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.select<AppState, ThemeMode>((s) => s.themeMode);
    return MaterialApp(
      title: 'HabitFlow',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: mode,
      home: const AppGate(),
    );
  }
}

/// Chooses the right screen from the app state and cross-fades between them.
class AppGate extends StatelessWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final Widget page;
    if (!s.ready) {
      page = const SplashScreen(key: ValueKey('splash'));
    } else if (s.initError != null && s.user == null) {
      page = Scaffold(
        key: const ValueKey('error'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(s.initError!, textAlign: TextAlign.center),
          ),
        ),
      );
    } else if (s.user == null && !s.seenOnboarding) {
      page = const OnboardingScreen(key: ValueKey('onboarding'));
    } else if (s.user == null) {
      page = const AuthScreen(key: ValueKey('auth'));
    } else if (s.habits.isEmpty) {
      page = const HabitSetupScreen(key: ValueKey('setup'));
    } else {
      page = const MainShell(key: ValueKey('shell'));
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutCubic,
      child: page,
    );
  }
}
