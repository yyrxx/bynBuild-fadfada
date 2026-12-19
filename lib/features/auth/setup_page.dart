import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets/common.dart';

/// Shown only when the APK was built without `--dart-define` credentials.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.onSubmit});

  final Future<void> Function(String url, String key) onSubmit;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  final _form = GlobalKey<FormState>();
  final _url = TextEditingController();
  final _key = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_url.text.trim(), _key.text.trim());
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 40, 22, 40),
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              gradient: AppColors.brandWide,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.forum_rounded, color: Colors.white, size: 34),
          ),
          const SizedBox(height: 22),
          const Text(
            'فضفضة · Fadfada',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'ربط المشروع بـ Supabase / Connect your Supabase project',
            style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.6),
          ),
          const SizedBox(height: 26),
          Form(
            key: _form,
            child: Column(
              children: [
                AppTextField(
                  controller: _url,
                  label: 'Project URL',
                  hint: 'https://xxxx.supabase.co',
                  keyboardType: TextInputType.url,
                  validator: (v) {
                    final value = (v ?? '').trim();
                    if (value.isEmpty) return 'required';
                    if (!value.startsWith('http')) return 'https://… only';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _key,
                  label: 'Anon key (public)',
                  hint: 'eyJhbGciOi…',
                  maxLines: 3,
                  validator: (v) =>
                      (v ?? '').trim().length < 40 ? 'invalid key' : null,
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 22),
          PrimaryButton(
            label: 'حفظ ومتابعة',
            loading: _busy,
            onPressed: _submit,
          ),
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.hairline),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'خطوات سريعة',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                SizedBox(height: 8),
                Text(
                  '1) أنشئ مشروعًا على supabase.com\n'
                  '2) شغّل ملف SQL المرفق داخل SQL Editor\n'
                  '3) Settings → API وانسخ URL + anon key هنا\n'
                  '4) لا تستخدم service_role في التطبيق أبدًا',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.9),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
