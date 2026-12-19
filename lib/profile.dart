import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core.dart';
import 'posts.dart';
import 'social.dart';
import 'package:image_picker/image_picker.dart';

class ListPage extends StatelessWidget {
  final String title;
  final bool saved;
  const ListPage({super.key, required this.title, this.saved = false});
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: bar(c, title),
        body: Bg(child: PostFeed(saved: saved, mine: !saved)),
      );
}

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  Map<String, dynamic>? _me;
  Object? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await db.from('profiles').select('nickname,show_nick,notify,username,bio,avatar_url,cover_url').maybeSingle();
      if (mounted) {
        setState(() {
          _me = r ?? {};
          _err = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  Future<void> _editNick() async {
    final ctl = TextEditingController(text: '${_me?['nickname'] ?? ''}');
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(context.t('set_nick')),
        content: TextField(controller: ctl, maxLength: 20, decoration: deco(context, context.t('nick_hint'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text(context.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(d, ctl.text.trim()), child: Text(context.t('save'))),
        ],
      ),
    );
    if (v == null || !mounted) return;
    try {
      await db.from('profiles').update({'nickname': v.isEmpty ? null : v}).eq('id', db.auth.currentUser!.id);
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
  }

  Future<void> _editProfile() async {
    final username = TextEditingController(text: '${_me?['username'] ?? ''}');
    final bio = TextEditingController(text: '${_me?['bio'] ?? ''}');
    final choice = await showDialog<bool>(context: context, builder: (d) => AlertDialog(
      title: const Text('تعديل الملف الشخصي'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: username, maxLength: 20, decoration: const InputDecoration(labelText: 'اسم المستخدم', hintText: 'username')),
        TextField(controller: bio, maxLength: 160, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'البايو')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('حفظ'))],
    ));
    if (choice != true || !mounted) return;
    final u = username.text.trim().replaceFirst(RegExp(r'^@'), '');
    if (u.isNotEmpty && !RegExp(r'^[a-zA-Z0-9_]{3,20}$').hasMatch(u)) {
      toast(context, 'اليوزر لازم يكون 3-20 حرف إنكليزي أو رقم أو _'); return;
    }
    try {
      await db.from('profiles').update({'username': u.isEmpty ? null : u, 'bio': bio.text.trim(), 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', db.auth.currentUser!.id);
      await _load();
    } catch (e) { if (mounted) toast(context, errText(context, e)); }
  }

  Future<void> _changeAvatar() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null || !mounted) return;
    try {
      final url = await uploadSocialMedia(file, 'avatars');
      await db.from('profiles').update({'avatar_url': url, 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', db.auth.currentUser!.id);
      await _load();
    } catch (e) { if (mounted) toast(context, errText(context, e)); }
  }

  Future<void> _logout() async {
    final guest = db.auth.currentUser?.isAnonymous == true;
    if (guest && !await confirm(context, context.t('logout'), context.t('guest_warn'))) return;
    try {
      await db.auth.signOut();
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
  }

  void _go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  Widget _tile(IconData i, String label, VoidCallback f) => Glass(
        pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        onTap: f,
        child: Row(children: [
          Icon(i),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
          const Icon(Icons.chevron_right_rounded),
        ]),
      );

  @override
  Widget build(BuildContext c) {
    Widget body;
    if (_err != null && _me == null) {
      body = ErrBox(msg: errText(c, _err!), onRetry: _load);
    } else if (_me == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final nick = '${_me!['nickname'] ?? ''}'.trim();
      final guest = db.auth.currentUser?.isAnonymous == true;
      body = ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        const SizedBox(height: 18),
        Center(child: GestureDetector(onTap: _changeAvatar, child: Stack(children: [
          CircleAvatar(radius: 48, backgroundColor: c.cs.primaryContainer,
            backgroundImage: (_me?['avatar_url'] as String?)?.isNotEmpty == true ? NetworkImage('${_me!['avatar_url']}') : null,
            child: (_me?['avatar_url'] as String?)?.isNotEmpty == true ? null : const Icon(Icons.person_rounded, size: 48)),
          Positioned(bottom: 0, right: 0, child: CircleAvatar(radius: 15, backgroundColor: c.cs.primary, child: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white))),
        ]))),
        const SizedBox(height: 12),
        Center(child: Text(nick.isEmpty ? c.t('anon') : nick, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        if ('${_me?['username'] ?? ''}'.isNotEmpty) Center(child: Text('@${_me!['username']}', style: TextStyle(color: c.cs.secondary))),
        if ('${_me?['bio'] ?? ''}'.trim().isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(30, 8, 30, 4), child: Text('${_me!['bio']}', textAlign: TextAlign.center, style: TextStyle(color: c.cs.onSurface.withAlpha(190)))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: FilledButton.tonalIcon(onPressed: _editProfile, icon: const Icon(Icons.edit_outlined), label: const Text('تعديل الملف الشخصي'))),
        if (guest)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text('${c.t('guest_acc')} · ${c.t('guest_warn')}', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: c.cs.onSurface.withAlpha(160))),
          ),
        const SizedBox(height: 14),
        _tile(Icons.badge_outlined, c.t('set_nick'), _editNick),
        _tile(Icons.bookmark_border_rounded, c.t('saved'), () => _go(ListPage(title: c.t('saved'), saved: true))),
        _tile(Icons.article_outlined, c.t('my_posts'), () => _go(ListPage(title: c.t('my_posts')))),
        _tile(Icons.settings_outlined, c.t('settings'), () => _go(const SettingsPage())),
        _tile(Icons.logout_rounded, c.t('logout'), _logout),
      ]);
    }
    return Scaffold(appBar: bar(c, c.t('me')), body: Bg(child: body));
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _notify = true, _showNick = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await db.from('profiles').select('show_nick,notify').maybeSingle();
      if (r != null && mounted) {
        setState(() {
          _notify = r['notify'] == true;
          _showNick = r['show_nick'] == true;
        });
      }
    } catch (_) {}
  }

  Future<void> _set(String col, bool v) async {
    try {
      await db.from('profiles').update({col: v}).eq('id', db.auth.currentUser!.id);
    } catch (e) {
      if (mounted) {
        toast(context, errText(context, e));
        _load();
      }
    }
  }

  Future<void> _unblockAll() async {
    try {
      await db.rpc('unblock_all');
      if (mounted) {
        toast(context, context.t('unblocked'));
        refreshTick.value++;
      }
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
  }

  Future<void> _deleteAccount() async {
    if (!await confirm(context, context.t('delete_acc'), context.t('delete_acc_msg')) || !mounted) return;
    try {
      await db.rpc('delete_my_account');
      await db.auth.signOut(scope: SignOutScope.local);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
  }

  Widget _head(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
        child: Text(s, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
      );

  @override
  Widget build(BuildContext c) {
    final lang = Localizations.localeOf(c).languageCode;
    final th = switch (themeN.value) { ThemeMode.light => 'light', ThemeMode.system => 'system', _ => 'dark' };
    return Scaffold(
      appBar: bar(c, c.t('settings')),
      body: Bg(
        child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          _head(c.t('language')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'ar', label: Text('العربية')),
                ButtonSegment(value: 'en', label: Text('English')),
              ],
              selected: {lang},
              onSelectionChanged: (s) async {
                await prefs.setString('lang', s.first);
                langN.value = s.first;
              },
            ),
          ),
          _head(c.t('theme')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 'dark', label: Text(c.t('th_dark'))),
                ButtonSegment(value: 'light', label: Text(c.t('th_light'))),
                ButtonSegment(value: 'system', label: Text(c.t('th_sys'))),
              ],
              selected: {th},
              onSelectionChanged: (s) async {
                await prefs.setString('theme', s.first);
                themeN.value = switch (s.first) { 'light' => ThemeMode.light, 'system' => ThemeMode.system, _ => ThemeMode.dark };
                if (mounted) setState(() {});
              },
            ),
          ),
          _head(c.t('notifs')),
          SwitchListTile(
            title: Text(c.t('notif_set')),
            value: _notify,
            onChanged: (v) {
              setState(() => _notify = v);
              _set('notify', v);
            },
          ),
          _head(c.t('privacy')),
          SwitchListTile(
            title: Text(c.t('show_nick')),
            value: _showNick,
            onChanged: (v) {
              setState(() => _showNick = v);
              _set('show_nick', v);
            },
          ),
          ListTile(leading: const Icon(Icons.block_flipped), title: Text(c.t('unblock_all')), onTap: _unblockAll),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: Text(c.t('privacy_pol')),
            onTap: () => showDialog<void>(
              context: c,
              builder: (d) => AlertDialog(
                title: Text(c.t('privacy_pol')),
                content: Text(c.t('privacy_txt')),
                actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(c.t('ok')))],
              ),
            ),
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined, color: Colors.redAccent),
            title: Text(c.t('delete_acc'), style: const TextStyle(color: Colors.redAccent)),
            onTap: _deleteAccount,
          ),
        ]),
      ),
    );
  }
}
