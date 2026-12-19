import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await AuthRepo.changePassword(_password.text);
      if (!mounted) return;
      toast(context, context.tr('done'));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('changePassword'))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          Form(
            key: _form,
            child: Column(
              children: [
                AppTextField(
                  controller: _password,
                  label: context.tr('newPassword'),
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
                  validator: (v) => AppValidators.match(v, _password.text, context.tr),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: context.tr('saveChanges'),
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class BlockedAccountsPage extends StatefulWidget {
  const BlockedAccountsPage({super.key});

  @override
  State<BlockedAccountsPage> createState() => _BlockedAccountsPageState();
}

class _BlockedAccountsPageState extends State<BlockedAccountsPage> {
  List<Profile> _profiles = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final ids = await SocialRepo.blockedIds();
      final map = await ProfileRepo.byIds(ids);
      if (!mounted) return;
      setState(() {
        _profiles = ids.map((id) => map[id]).whereType<Profile>().toList();
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _unblock(String userId) async {
    try {
      await SocialRepo.unblock(userId);
      await _load();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('blockedAccounts'))),
      child: _loading
          ? const LoadingState()
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : _profiles.isEmpty
                  ? EmptyState(
                      icon: Icons.block_rounded, title: context.tr('empty'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
                      itemCount: _profiles.length,
                      itemBuilder: (context, i) {
                        final p = _profiles[i];
                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          radius: 18,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              AppAvatar(
                                  url: p.avatarUrl, name: p.displayName, size: 40),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      '@${p.username}',
                                      style: const TextStyle(
                                          fontSize: 10.8, color: AppColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () => _unblock(p.id),
                                child: Text(
                                  context.tr('unblock'),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.violet,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
