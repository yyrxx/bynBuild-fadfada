import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_state.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart';

// ---------------------------------------------------------------------------
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 30, 22, 30),
        children: [
          const SizedBox(height: 30),
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                gradient: AppColors.brandWide,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.violet.withOpacity(0.38),
                    blurRadius: 44,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: const Icon(Icons.forum_rounded, color: Colors.white, size: 46),
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'فضفضة',
              style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: 1.2),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              context.tr('tagline'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: AppColors.muted, height: 1.7),
            ),
          ),
          const SizedBox(height: 34),
          const _FeatureRow(
            icon: Icons.visibility_off_rounded,
            title: 'انشر بلا اسم',
            body: 'منشورات وتعليقات مجهولة تُدار بالكامل من صاحبها',
          ),
          const _FeatureRow(
            icon: Icons.groups_rounded,
            title: 'مجموعات وقصص',
            body: 'مجتمعات عامة وخاصة، قصص 24 ساعة، وإشعارات فورية',
          ),
          const _FeatureRow(
            icon: Icons.shield_rounded,
            title: 'خصوصية على مستوى قاعدة البيانات',
            body: 'حظر، بلاغات، وصلاحيات محمية عبر RLS وليس الواجهة فقط',
          ),
          const SizedBox(height: 30),
          PrimaryButton(
            label: context.tr('register'),
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterPage()),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              ),
              child: Text(
                '${context.tr('haveAccount')} ${context.tr('login')}',
                style: const TextStyle(
                  color: AppColors.violet,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _FeatureRow({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        radius: 20,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(colors: [
                  AppColors.violet.withOpacity(0.28),
                  AppColors.blue.withOpacity(0.18),
                ]),
              ),
              child: Icon(icon, size: 21, color: AppColors.violet),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(body,
                      style: const TextStyle(
                          fontSize: 11.8, color: AppColors.muted, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthRepo.signIn(_email.text, _password.text);
      if (!mounted) return;
      await context.read<AuthController>().refresh();
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, context.tr));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('login'))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        children: [
          const SizedBox(height: 8),
          Text(
            context.tr('welcomeBack'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('tagline'),
            style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 26),
          Form(
            key: _form,
            child: Column(
              children: [
                AppTextField(
                  controller: _email,
                  label: context.tr('email'),
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: const Icon(Icons.alternate_email_rounded, size: 20),
                  validator: (v) => AppValidators.email(v, context.tr),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _password,
                  label: context.tr('password'),
                  obscure: _hide,
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hide ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                      size: 19,
                    ),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                  validator: (v) => AppValidators.password(v, context.tr),
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
          ],
          const SizedBox(height: 22),
          PrimaryButton(
            label: context.tr('login'),
            loading: _busy,
            onPressed: _submit,
          ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ForgotPasswordPage()),
              ),
              child: Text(
                context.tr('forgotPassword'),
                style: const TextStyle(fontSize: 12.5, color: AppColors.violet),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const RegisterPage()),
              ),
              child: Text(
                '${context.tr('noAccount')} ${context.tr('register')}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _display = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _display.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final free = await AuthRepo.isUsernameFree(_username.text);
      if (!free) {
        setState(() => _error = context.tr('usernameTaken'));
        return;
      }
      final res = await AuthRepo.signUp(
        email: _email.text,
        password: _password.text,
        username: _username.text.trim(),
        displayName: _display.text.trim(),
      );
      if (!mounted) return;
      if (res.session == null) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(ctx.tr('register')),
            content: Text(ctx.tr('emailUnconfirmed')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(ctx.tr('ok')),
              ),
            ],
          ),
        );
        if (!mounted) return;
        Navigator.of(context).popUntil((r) => r.isFirst);
        return;
      }
      await context.read<AuthController>().refresh();
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, context.tr));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('register'))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        children: [
          const SizedBox(height: 6),
          Text(
            context.tr('joinFadfada'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('createYourAccount'),
            style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 22),
          Form(
            key: _form,
            child: Column(
              children: [
                AppTextField(
                  controller: _username,
                  label: context.tr('username'),
                  hint: 'fadfada_user',
                  prefixIcon: const Icon(Icons.alternate_email_rounded, size: 20),
                  formatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9_]')),
                    LengthLimitingTextInputFormatter(24),
                  ],
                  validator: (v) => AppValidators.username(v, context.tr),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _display,
                  label: context.tr('displayName'),
                  prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                  maxLength: 60,
                  validator: (v) => AppValidators.notEmpty(v, context.tr),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _email,
                  label: context.tr('email'),
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20),
                  validator: (v) => AppValidators.email(v, context.tr),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _password,
                  label: context.tr('password'),
                  obscure: true,
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  validator: (v) => AppValidators.password(v, context.tr),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _confirm,
                  label: context.tr('confirmPassword'),
                  obscure: true,
                  prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
                  validator: (v) =>
                      AppValidators.match(v, _password.text, context.tr),
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
          ],
          const SizedBox(height: 22),
          PrimaryButton(
            label: context.tr('register'),
            loading: _busy,
            onPressed: _submit,
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              ),
              child: Text(
                '${context.tr('haveAccount')} ${context.tr('login')}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthRepo.resetPassword(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, context.tr));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('forgotPassword'))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        children: [
          const Icon(Icons.mark_email_read_rounded, size: 48, color: AppColors.violet),
          const SizedBox(height: 18),
          if (_sent)
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Text(
                    context.tr('resetSent'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, height: 1.6),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: context.tr('ok'),
                    onPressed: () => Navigator.pop(context),
                    expand: false,
                    height: 44,
                  ),
                ],
              ),
            )
          else ...[
            Form(
              key: _form,
              child: AppTextField(
                controller: _email,
                label: context.tr('email'),
                keyboardType: TextInputType.emailAddress,
                prefixIcon: const Icon(Icons.alternate_email_rounded, size: 20),
                validator: (v) => AppValidators.email(v, context.tr),
                onSubmitted: (_) => _submit(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: context.tr('send'),
              loading: _busy,
              onPressed: _submit,
            ),
          ],
        ],
      ),
    );
  }
}
