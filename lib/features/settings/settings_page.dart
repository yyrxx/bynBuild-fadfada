import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/config.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart';
import '../admin/admin_gate.dart';
import '../profile/edit_profile_page.dart';
import 'change_password_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _busy = false;

  Future<void> _patch(String field, bool value) async {
    setState(() => _busy = true);
    try {
      await ProfileRepo.update({field: value});
      if (!mounted) return;
      await context.read<AuthController>().refresh();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final auth = context.watch<AuthController>();
    final me = auth.profile;

    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 34),
        children: [
          GlassCard(
            radius: 22,
            padding: const EdgeInsets.all(14),
            onTap: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const EditProfilePage()),
              );
              if (updated == true) await auth.refresh();
            },
            child: Row(
              children: [
                AppAvatar(
                  url: me?.avatarUrl,
                  name: me?.displayName,
                  size: 52,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        me?.displayName ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '@${me?.username ?? ''}',
                        style:
                            const TextStyle(fontSize: 11.5, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    size: 20, color: AppColors.muted),
              ],
            ),
          ),
          _label(context.tr('theme')),
          GlassCard(
            radius: 20,
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                _choice(
                  context,
                  label: context.tr('darkMode'),
                  icon: Icons.dark_mode_rounded,
                  active: app.themeMode == ThemeMode.dark,
                  onTap: () => app.setTheme(ThemeMode.dark),
                ),
                _choice(
                  context,
                  label: context.tr('lightMode'),
                  icon: Icons.light_mode_rounded,
                  active: app.themeMode == ThemeMode.light,
                  onTap: () => app.setTheme(ThemeMode.light),
                ),
                _choice(
                  context,
                  label: context.tr('systemMode'),
                  icon: Icons.brightness_auto_rounded,
                  active: app.themeMode == ThemeMode.system,
                  onTap: () => app.setTheme(ThemeMode.system),
                ),
              ],
            ),
          ),
          _label(context.tr('language')),
          GlassCard(
            radius: 20,
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                _choice(
                  context,
                  label: context.tr('arabic'),
                  icon: Icons.translate_rounded,
                  active: app.locale.languageCode == 'ar',
                  onTap: () => app.setLocale('ar'),
                ),
                _choice(
                  context,
                  label: context.tr('english'),
                  icon: Icons.language_rounded,
                  active: app.locale.languageCode == 'en',
                  onTap: () => app.setLocale('en'),
                ),
              ],
            ),
          ),
          _label(context.tr('privacy')),
          GlassCard(
            radius: 20,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _switchTile(
                  title: context.tr('showFollowers'),
                  value: me?.showFollowers ?? true,
                  field: 'show_followers',
                ),
                _switchTile(
                  title: context.tr('showFollowing'),
                  value: me?.showFollowing ?? true,
                  field: 'show_following',
                ),
                _switchTile(
                  title: context.tr('showGroups'),
                  value: me?.showGroups ?? true,
                  field: 'show_groups',
                ),
                _switchTile(
                  title: context.tr('defaultAnonymous'),
                  value: me?.anonymousByDefault ?? false,
                  field: 'anonymous_by_default',
                  last: true,
                ),
              ],
            ),
          ),
          _label(context.tr('account')),
          GlassCard(
            radius: 20,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded, size: 20),
                  title: Text(context.tr('changePassword'),
                      style: const TextStyle(fontSize: 13.5)),
                  trailing: const Icon(Icons.chevron_right_rounded,
                      size: 18, color: AppColors.muted),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.block_rounded, size: 20),
                  title: Text(context.tr('blockedAccounts'),
                      style: const TextStyle(fontSize: 13.5)),
                  trailing: const Icon(Icons.chevron_right_rounded,
                      size: 18, color: AppColors.muted),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BlockedAccountsPage()),
                  ),
                ),
                if (auth.isAdmin)
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings_outlined,
                        size: 20, color: AppColors.violet),
                    title: Text(context.tr('adminPanel'),
                        style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.violet,
                            fontWeight: FontWeight.w700)),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        size: 18, color: AppColors.muted),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdminGatePage()),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: GhostButton(
              label: context.tr('logout'),
              icon: Icons.logout_rounded,
              color: AppColors.danger,
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  title: context.tr('logout'),
                  destructive: true,
                );
                if (!ok || !mounted) return;
                await auth.signOut();
                if (!mounted) return;
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Fadfada · ${AppConfig.appVersion}',
              style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
            letterSpacing: 0.4,
          ),
        ),
      );

  Widget _choice(
    BuildContext context, {
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: active ? AppColors.brand : null,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: active ? Colors.white : AppColors.muted),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: active ? Colors.white : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _switchTile({
    required String title,
    required bool value,
    required String field,
    bool last = false,
  }) {
    return Column(
      children: [
        SwitchListTile(
          value: value,
          activeColor: AppColors.violet,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          title: Text(title, style: const TextStyle(fontSize: 13)),
          onChanged: _busy ? null : (v) => _patch(field, v),
        ),
        if (!last)
          Divider(height: 1, color: Colors.white.withOpacity(0.05), indent: 14),
      ],
    );
  }
}
