import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:habitflow/core/theme.dart';
import 'package:habitflow/logic/app_state.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final s = context.read<AppState>();
    String? err;
    if (_signUp && _password.text != _confirm.text) {
      err = 'Passwords do not match.';
    } else if (_name.text.trim().isEmpty || _password.text.isEmpty) {
      err = 'Please enter your name and password.';
    } else {
      err = _signUp ? await s.signUp(_name.text, _password.text) : await s.login(_name.text, _password.text);
    }
    if (!mounted) return; // success switches screens and disposes this one
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  void _toggle() {
    setState(() {
      _signUp = !_signUp;
      _error = null;
      _confirm.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, top + 36, 24, 44),
            decoration: const BoxDecoration(
              gradient: kBrandGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(44)),
            ),
            child: Column(children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                    color: Colors.white.withAlpha(40),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withAlpha(90), width: 2)),
                child: const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 46),
              ),
              const SizedBox(height: 14),
              const Text('HabitFlow',
                  style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(_signUp ? 'Create your account' : 'Welcome back',
                    key: ValueKey(_signUp), style: TextStyle(color: Colors.white.withAlpha(210), fontSize: 16)),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(children: [
              TextField(
                controller: _name,
                maxLength: 24,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                    labelText: 'Name', counterText: '', prefixIcon: Icon(Icons.person_rounded)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _password,
                obscureText: _obscure,
                textInputAction: _signUp ? TextInputAction.next : TextInputAction.done,
                onSubmitted: (_) {
                  if (!_signUp) _submit();
                },
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: _signUp
                    ? Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: TextField(
                          controller: _confirm,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          decoration: const InputDecoration(
                              labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_outline_rounded)),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                child: _error == null
                    ? const SizedBox(width: double.infinity)
                    : Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: const Color(0xFFE5484D).withAlpha(30),
                            borderRadius: BorderRadius.circular(14)),
                        child: Row(children: [
                          const Icon(Icons.error_outline_rounded, color: Color(0xFFE5484D), size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(_error!,
                                  style: const TextStyle(color: Color(0xFFE5484D), fontWeight: FontWeight.w600))),
                        ]),
                      ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(_signUp ? 'Sign up' : 'Log in'),
              ),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(_signUp ? 'Already have an account?' : 'New here?',
                    style: TextStyle(color: theme.colorScheme.onSurface.withAlpha(170))),
                TextButton(onPressed: _toggle, child: Text(_signUp ? 'Log in' : 'Create account')),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
