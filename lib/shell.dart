import 'package:flutter/material.dart';

import 'core.dart';
import 'posts.dart';
import 'profile.dart';
import 'social.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;

  Future<void> _compose() async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const ComposePage()));
    if (ok == true) refreshTick.value++;
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: IndexedStack(index: _i, children: const [FeedTab(), ExploreTab(), GroupsTab(), ProfileTab()]),
        floatingActionButton: _i == 2
            ? null
            : FloatingActionButton.extended(
                onPressed: _compose,
                icon: const Icon(Icons.edit_outlined),
                label: Text(c.t('vent')),
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _i,
          onDestinationSelected: (v) => setState(() => _i = v),
          backgroundColor: c.dark ? const Color(0xFF160F3E) : const Color(0xFFEDEBFF),
          surfaceTintColor: Colors.transparent,
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: c.t('home')),
            NavigationDestination(icon: const Icon(Icons.explore_outlined), selectedIcon: const Icon(Icons.explore_rounded), label: c.t('explore')),
            NavigationDestination(icon: const Icon(Icons.groups_outlined), selectedIcon: const Icon(Icons.groups_rounded), label: 'الكروبات'),
            NavigationDestination(icon: const Icon(Icons.person_outline_rounded), selectedIcon: const Icon(Icons.person_rounded), label: c.t('me')),
          ],
        ),
      );
}

// ---------------------------------------------------------------- home
class FeedTab extends StatefulWidget {
  const FeedTab({super.key});
  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> {
  String? _cat;
  String _sort = 'new';
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    refreshTick.addListener(_loadUnread);
    _loadUnread();
  }

  @override
  void dispose() {
    refreshTick.removeListener(_loadUnread);
    super.dispose();
  }

  Future<void> _loadUnread() async {
    try {
      final r = await db.from('notifications').select('id').eq('read', false).limit(99);
      if (mounted) setState(() => _unread = r.length);
    } catch (_) {}
  }

  Future<void> _openNotifs() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
    _loadUnread();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: bar(c, 'FADFADA', actions: [
          IconButton(
            onPressed: _openNotifs,
            icon: Badge(
              isLabelVisible: _unread > 0,
              label: Text('$_unread'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
        ]),
        body: Bg(
          child: Column(children: [
            const SizedBox(height: 6),
            const StoryStrip(),
            CatBar(sel: _cat, onSel: (v) => setState(() => _cat = v)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 'new', label: Text(c.t('latest'))),
                  ButtonSegment(value: 'top', label: Text(c.t('top'))),
                ],
                selected: {_sort},
                onSelectionChanged: (s) => setState(() => _sort = s.first),
              ),
            ),
            Expanded(child: PostFeed(key: ValueKey('$_cat|$_sort'), cat: _cat, sort: _sort)),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- explore
class ExploreTab extends StatefulWidget {
  const ExploreTab({super.key});
  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab> {
  final _ctl = TextEditingController();
  String _q = '';
  String? _cat;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _submit(String v) {
    final m = RegExp(r'fadfada://post/([0-9a-fA-F-]{36})').firstMatch(v);
    if (m != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => PostPage(id: m.group(1))));
      return;
    }
    setState(() => _q = v.trim());
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: bar(c, c.t('explore')),
        body: Bg(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
              child: TextField(
                controller: _ctl,
                textInputAction: TextInputAction.search,
                onSubmitted: _submit,
                decoration: deco(c, c.t('search'), prefix: const Icon(Icons.search_rounded)).copyWith(
                  suffixIcon: _q.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _ctl.clear();
                            setState(() => _q = '');
                          },
                        ),
                ),
              ),
            ),
            CatBar(sel: _cat, onSel: (v) => setState(() => _cat = v)),
            if (_q.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(c.t('trending_now'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ),
            Expanded(
              child: PostFeed(
                key: ValueKey('$_q|$_cat'),
                cat: _cat,
                search: _q.isEmpty ? null : _q,
                sort: _q.isEmpty ? 'top' : 'new',
              ),
            ),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- notifications
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>>? _n;
  Object? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await db.from('notifications').select().order('created_at', ascending: false).limit(50);
      if (!mounted) return;
      setState(() {
        _n = r;
        _err = null;
      });
      await db.rpc('mark_notifications_read');
    } catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext c) {
    Widget body;
    final n = _n;
    if (_err != null && n == null) {
      body = ErrBox(msg: errText(c, _err!), onRetry: _load);
    } else if (n == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (n.isEmpty) {
      body = Center(child: Text(c.t('no_notifs')));
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        itemCount: n.length,
        itemBuilder: (_, i) {
          final x = n[i];
          final unread = x['read'] == false;
          return Glass(
            onTap: x['post_id'] == null
                ? null
                : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostPage(id: '${x['post_id']}'))),
            child: Row(children: [
              Icon(Icons.mode_comment_outlined, color: unread ? c.cs.secondary : null),
              const SizedBox(width: 12),
              Expanded(child: Text(c.t('n_comment'), style: TextStyle(fontWeight: unread ? FontWeight.w700 : FontWeight.w400))),
              Text(ago(c, '${x['created_at']}'), style: TextStyle(fontSize: 12, color: c.cs.onSurface.withAlpha(150))),
            ]),
          );
        },
      );
    }
    return Scaffold(appBar: bar(c, c.t('notifs')), body: Bg(child: body));
  }
}
