import 'package:flutter/material.dart';

import 'core.dart';

class SetupPage extends StatelessWidget {
  const SetupPage({super.key});

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Bg(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Logo(),
                  const SizedBox(height: 24),
                  Text(c.t('setup_t'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Text(c.t('setup_m'), textAlign: TextAlign.center),
                ]),
              ),
            ),
          ),
        ),
      );
}

class LangPage extends StatelessWidget {
  const LangPage({super.key});

  Future<void> _pick(String l) async {
    await prefs.setString('lang', l);
    langN.value = l;
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Bg(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Logo(),
                  const SizedBox(height: 32),
                  const Text('اختر اللغة · Choose language', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 20),
                  SizedBox(width: double.infinity, child: FilledButton(onPressed: () => _pick('ar'), child: const Text('العربية'))),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: OutlinedButton(onPressed: () => _pick('en'), child: const Text('English'))),
                ]),
              ),
            ),
          ),
        ),
      );
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _e = TextEditingController();
  final _p = TextEditingController();
  bool _signup = false, _busy = false;

  @override
  void dispose() {
    _e.dispose();
    _p.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _submit() async {
    final em = _e.text.trim();
    final pw = _p.text;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(em)) {
      toast(context, context.t('v_email'));
      return;
    }
    if (pw.length < 6) {
      toast(context, context.t('v_pass'));
      return;
    }
    await _run(() async {
      if (_signup) {
        final r = await db.auth.signUp(email: em, password: pw);
        if (r.session == null && mounted) toast(context, context.t('check_mail'));
      } else {
        await db.auth.signInWithPassword(email: em, password: pw);
      }
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Bg(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  const Logo(),
                  const SizedBox(height: 10),
                  Text(c.t('tagline'), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  Glass(
                    pad: const EdgeInsets.all(18),
                    child: Column(children: [
                      TextField(
                        controller: _e,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        autofillHints: const [AutofillHints.email],
                        decoration: deco(c, c.t('email'), prefix: const Icon(Icons.mail_outline_rounded)),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _p,
                        obscureText: true,
                        textDirection: TextDirection.ltr,
                        onSubmitted: (_) => _busy ? null : _submit(),
                        decoration: deco(c, c.t('password'), prefix: const Icon(Icons.lock_outline_rounded)),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : _submit,
                          child: _busy
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(c.t(_signup ? 'signup' : 'login')),
                        ),
                      ),
                      TextButton(
                        onPressed: _busy ? null : () => setState(() => _signup = !_signup),
                        child: Text(c.t(_signup ? 'to_login' : 'to_signup')),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _run(() async {
                        await db.auth.signInAnonymously();
                      }),
                      icon: const Icon(Icons.person_outline_rounded),
                      label: Text(c.t('guest')),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(c.t('priv_note'), textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: c.cs.onSurface.withAlpha(150))),
                ]),
              ),
            ),
          ),
        ),
      );
}
