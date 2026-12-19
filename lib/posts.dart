import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core.dart';
import 'social.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

Future<String?> pickReason(BuildContext c) => showDialog<String>(
      context: c,
      builder: (d) => SimpleDialog(
        title: Text(c.t('report_why')),
        children: [
          for (final k in ['spam', 'harass', 'hate', 'self', 'other'])
            SimpleDialogOption(onPressed: () => Navigator.pop(d, k), child: Text(c.t('r_$k'))),
        ],
      ),
    );

// ---------------------------------------------------------------- feed list
class PostFeed extends StatefulWidget {
  final String? cat, search;
  final String sort;
  final bool saved, mine;
  final String? groupId;
  const PostFeed({super.key, this.cat, this.search, this.sort = 'new', this.saved = false, this.mine = false, this.groupId});
  @override
  State<PostFeed> createState() => _PostFeedState();
}

class _PostFeedState extends State<PostFeed> {
  static const _n = 15;
  final _items = <Map<String, dynamic>>[];
  final _sc = ScrollController();
  bool _loading = true, _more = true, _busyMore = false;
  Object? _err;

  @override
  void initState() {
    super.initState();
    _sc.addListener(() {
      if (_sc.hasClients && _sc.position.pixels > _sc.position.maxScrollExtent - 400) _loadMore();
    });
    refreshTick.addListener(_tick);
    _reload();
  }

  @override
  void dispose() {
    refreshTick.removeListener(_tick);
    _sc.dispose();
    super.dispose();
  }

  void _tick() => _reload(silent: true);

  Future<List<Map<String, dynamic>>> _fetch(int from) async {
    var q = db.from('feed').select();
    if (widget.cat != null) q = q.eq('category', widget.cat!);
    if (widget.saved) q = q.eq('saved', true);
    if (widget.mine) q = q.eq('mine', true);
    if (widget.groupId != null) q = q.eq('group_id', widget.groupId!);
    if (widget.sort == 'top') {
      q = q.gte('created_at', DateTime.now().toUtc().subtract(const Duration(days: 7)).toIso8601String());
    }
    final s = widget.search?.trim();
    if (s != null && s.isNotEmpty) q = q.ilike('body', '%${s.replaceAll(RegExp(r'[%_]'), ' ')}%');
    if (widget.sort == 'top') {
      return await q.order('likes_count', ascending: false).order('comments_count', ascending: false).range(from, from + _n - 1);
    }
    return await q.order('created_at', ascending: false).range(from, from + _n - 1);
  }

  Future<void> _reload({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _err = null;
      });
    }
    try {
      final rows = await _fetch(0);
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(rows);
        _more = rows.length == _n;
        _loading = false;
        _err = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (silent && _items.isNotEmpty) {
        toast(context, errText(context, e));
      } else {
        setState(() {
          _err = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_busyMore || !_more || _loading) return;
    _busyMore = true;
    try {
      final rows = await _fetch(_items.length);
      if (!mounted) return;
      setState(() {
        _items.addAll(rows);
        _more = rows.length == _n;
      });
    } catch (e) {
      if (mounted) {
        toast(context, errText(context, e));
        setState(() => _more = false);
      }
    } finally {
      _busyMore = false;
    }
  }

  @override
  Widget build(BuildContext c) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_err != null && _items.isEmpty) return ErrBox(msg: errText(c, _err!), onRetry: _reload);
    return RefreshIndicator(
      onRefresh: () => _reload(silent: true),
      child: _items.isEmpty
          ? ListView(children: [const SizedBox(height: 120), Center(child: Text(c.t('empty')))])
          : ListView.builder(
              controller: _sc,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 4, bottom: 96),
              itemCount: _items.length + (_more ? 1 : 0),
              itemBuilder: (_, i) {
                if (i >= _items.length) {
                  return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
                }
                final p = _items[i];
                return PostCard(
                  key: ValueKey(p['id']),
                  post: p,
                  onGone: () => setState(() => _items.removeWhere((x) => x['id'] == p['id'])),
                );
              },
            ),
    );
  }
}

// ---------------------------------------------------------------- post card
class PostCard extends StatefulWidget {
  final Map<String, dynamic> post;
  final bool detail;
  final VoidCallback? onGone;
  const PostCard({super.key, required this.post, this.detail = false, this.onGone});
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  Map<String, dynamic> get p => widget.post;
  int _n(String k) => (p[k] as num?)?.toInt() ?? 0;

  Future<void> _toggle(String flag, String fn, [String? counter]) async {
    final was = p[flag] == true;
    setState(() {
      p[flag] = !was;
      if (counter != null) p[counter] = _n(counter) + (was ? -1 : 1);
    });
    try {
      await db.rpc(fn, params: {'p_post': p['id'], 'p_on': !was});
    } catch (e) {
      if (!mounted) return;
      setState(() {
        p[flag] = was;
        if (counter != null) p[counter] = _n(counter) + (was ? 1 : -1);
      });
      toast(context, errText(context, e));
    }
  }

  Future<void> _do(Future<dynamic> Function() f, String okKey, {VoidCallback? then}) async {
    try {
      await f();
      if (!mounted) return;
      toast(context, context.t(okKey));
      then?.call();
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
  }

  Future<void> _menu(String v) async {
    switch (v) {
      case 'copy':
        await Clipboard.setData(ClipboardData(text: 'fadfada://post/${p['id']}'));
        if (mounted) toast(context, context.t('link_copied'));
      case 'report':
        final r = await pickReason(context);
        if (r == null || !mounted) return;
        await _do(() => db.rpc('report_item', params: {'p_type': 'post', 'p_id': p['id'], 'p_reason': r}), 'reported');
      case 'block':
        if (!await confirm(context, context.t('block'), context.t('block_confirm')) || !mounted) return;
        await _do(() => db.rpc('block_author', params: {'p_type': 'post', 'p_id': p['id']}), 'blocked', then: widget.onGone);
      case 'del':
        if (!await confirm(context, context.t('delete'), context.t('sure')) || !mounted) return;
        await _do(() => db.rpc('delete_post', params: {'p_post': p['id']}), 'deleted', then: widget.onGone);
      case 'cm':
        final off = p['comments_disabled'] != true;
        await _do(() => db.rpc('set_comments_off', params: {'p_post': p['id'], 'p_off': off}), off ? 'disable_cm' : 'enable_cm');
        if (mounted) setState(() => p['comments_disabled'] = off);
    }
  }

  Future<void> _open() async {
    if (widget.detail) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => PostPage(post: p)));
    if (mounted) setState(() {});
  }

  Widget _btn(IconData i, String? label, bool on, VoidCallback f, Color col) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: f,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 20, color: on ? col : null),
            if (label != null) ...[const SizedBox(width: 5), Text(label)],
          ]),
        ),
      );

  @override
  Widget build(BuildContext c) {
    final mine = p['mine'] == true;
    final nick = (p['author_nick'] as String?)?.trim();
    final cat = '${p['category']}';
    final liked = p['liked'] == true, saved = p['saved'] == true;
    return Glass(
      onTap: widget.detail ? null : _open,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          (p['author_avatar_url'] as String?)?.isNotEmpty == true
              ? CircleAvatar(radius: 18, backgroundImage: NetworkImage('${p['author_avatar_url']}'))
              : Avatar(seed: '${p['id']}'),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nick == null || nick.isEmpty ? c.t('anon') : nick, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${c.t('cat_$cat')} · ${ago(c, '${p['created_at']}')}', style: TextStyle(fontSize: 12, color: c.cs.onSurface.withAlpha(150))),
            ]),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz),
            onSelected: _menu,
            itemBuilder: (_) => [
              PopupMenuItem(value: 'copy', child: Text(c.t('copy_link'))),
              if (mine) PopupMenuItem(value: 'cm', child: Text(c.t(p['comments_disabled'] == true ? 'enable_cm' : 'disable_cm'))),
              if (mine) PopupMenuItem(value: 'del', child: Text(c.t('delete'))),
              if (!mine) PopupMenuItem(value: 'report', child: Text(c.t('report'))),
              if (!mine) PopupMenuItem(value: 'block', child: Text(c.t('block'))),
            ],
          ),
        ]),
        const SizedBox(height: 10),
        Text(
          '${p['body'] ?? ''}',
          maxLines: widget.detail ? null : 8,
          overflow: widget.detail ? null : TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, height: 1.6),
        ),
        if (p['media_url'] != null && '${p['media_url']}'.isNotEmpty) ...[
          const SizedBox(height: 10),
          _PostMedia(url: '${p['media_url']}', type: '${p['media_type'] ?? 'image'}'),
        ],
        const SizedBox(height: 8),
        Row(children: [
          _btn(liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, '${_n('likes_count')}', liked, () => _toggle('liked', 'set_like', 'likes_count'), Colors.pinkAccent),
          _btn(Icons.mode_comment_outlined, '${_n('comments_count')}', false, _open, c.cs.secondary),
          const Spacer(),
          _btn(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, null, saved, () => _toggle('saved', 'set_save'), c.cs.secondary),
        ]),
      ]),
    );
  }
}

// ---------------------------------------------------------------- post page
class PostPage extends StatefulWidget {
  final Map<String, dynamic>? post;
  final String? id;
  const PostPage({super.key, this.post, this.id});
  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  Map<String, dynamic>? _p;
  List<Map<String, dynamic>> _cm = [];
  bool _loading = true, _sending = false;
  Object? _err;
  final _ctl = TextEditingController();

  String get _id => '${widget.post?['id'] ?? widget.id}';

  @override
  void initState() {
    super.initState();
    _p = widget.post;
    _load();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final fresh = await db.from('feed').select().eq('id', _id).maybeSingle();
      final cm = fresh == null
          ? <Map<String, dynamic>>[]
          : await db.from('comments_feed').select().eq('post_id', _id).order('created_at', ascending: true).limit(300);
      if (!mounted) return;
      setState(() {
        final old = _p;
        if (fresh == null) {
          _p = null;
        } else if (old != null) {
          old
            ..clear()
            ..addAll(fresh);
        } else {
          _p = fresh;
        }
        _cm = cm;
        _loading = false;
        _err = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _err = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _send() async {
    final text = _ctl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await db.rpc('add_comment', params: {'p_post': _id, 'p_body': text});
      _ctl.clear();
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _cmMenu(String v, Map<String, dynamic> cm) async {
    try {
      if (v == 'del') {
        await db.rpc('delete_comment', params: {'p_id': cm['id']});
      } else if (v == 'report') {
        final r = await pickReason(context);
        if (r == null) return;
        await db.rpc('report_item', params: {'p_type': 'comment', 'p_id': cm['id'], 'p_reason': r});
        if (mounted) toast(context, context.t('reported'));
        return;
      } else if (v == 'block') {
        if (!await confirm(context, context.t('block_c'), context.t('block_confirm'))) return;
        await db.rpc('block_author', params: {'p_type': 'comment', 'p_id': cm['id']});
        if (mounted) toast(context, context.t('blocked'));
      }
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
  }

  @override
  Widget build(BuildContext c) {
    final p = _p;
    Widget body;
    if (_loading && p == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_err != null && p == null) {
      body = ErrBox(msg: errText(c, _err!), onRetry: () {
        setState(() => _loading = true);
        _load();
      });
    } else if (p == null) {
      body = Center(child: Text(c.t('post_gone')));
    } else {
      final off = p['comments_disabled'] == true;
      body = Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
            PostCard(post: p, detail: true, onGone: () => Navigator.pop(c)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Text(c.t('comments'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ),
            if (_cm.isEmpty)
              Padding(padding: const EdgeInsets.all(20), child: Center(child: Text(c.t('no_comments'), textAlign: TextAlign.center))),
            for (final cm in _cm)
              Glass(
                key: ValueKey(cm['id']),
                pad: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Avatar(seed: '${cm['id']}', r: 14),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${c.t('anon')} · ${ago(c, '${cm['created_at']}')}', style: TextStyle(fontSize: 12, color: c.cs.onSurface.withAlpha(150))),
                      const SizedBox(height: 4),
                      Text('${cm['body']}', style: const TextStyle(height: 1.5)),
                    ]),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 20),
                    onSelected: (v) => _cmMenu(v, cm),
                    itemBuilder: (_) => cm['mine'] == true
                        ? [PopupMenuItem(value: 'del', child: Text(c.t('delete')))]
                        : [
                            PopupMenuItem(value: 'report', child: Text(c.t('report'))),
                            PopupMenuItem(value: 'block', child: Text(c.t('block_c'))),
                          ],
                  ),
                ]),
              ),
          ]),
        ),
        if (off)
          Padding(padding: const EdgeInsets.all(14), child: SafeArea(top: false, child: Text(c.t('comments_off'))))
        else
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _ctl,
                    maxLength: 500,
                    minLines: 1,
                    maxLines: 4,
                    decoration: deco(c, c.t('add_comment')).copyWith(counterText: ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
                ),
              ]),
            ),
          ),
      ]);
    }
    return Scaffold(appBar: bar(c, c.t('post')), body: Bg(child: body));
  }
}

// ---------------------------------------------------------------- compose
class ComposePage extends StatefulWidget {
  final String? groupId;
  const ComposePage({super.key, this.groupId});
  @override
  State<ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends State<ComposePage> {
  final _ctl = TextEditingController();
  String _cat = 'general';
  bool _busy = false;
  XFile? _media;
  String? _mediaType;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _pickMedia(bool video) async {
    final picker = ImagePicker();
    final file = video ? await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 2))
        : await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file != null) setState(() { _media = file; _mediaType = video ? 'video' : 'image'; });
  }

  Future<void> _publish() async {
    final text = _ctl.text.trim();
    if (text.length < 3) {
      toast(context, context.t('too_short'));
      return;
    }
    if (crisisText(text)) {
      final go = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text(context.t('crisis_t')),
          content: Text(context.t('crisis_m')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: Text(context.t('edit'))),
            TextButton(onPressed: () => Navigator.pop(d, true), child: Text(context.t('continue_pub'))),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    if (!await confirm(context, context.t('confirm_pub'), context.t('confirm_pub_msg')) || !mounted) return;
    setState(() => _busy = true);
    try {
      final postId = await db.rpc('create_post', params: {'p_body': text, 'p_category': _cat});
      final updates = <String, dynamic>{};
      if (widget.groupId != null) updates['group_id'] = widget.groupId;
      if (_media != null) {
        final url = await uploadSocialMedia(_media!, 'posts');
        updates['media_url'] = url;
        updates['media_type'] = _mediaType;
      }
      if (updates.isNotEmpty) await db.from('posts').update(updates).eq('id', postId);
      if (!mounted) return;
      toast(context, context.t('posted'));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        toast(context, errText(context, e));
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: bar(c, c.t('new_vent')),
        body: Bg(
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              TextField(
                controller: _ctl,
                maxLength: 1000,
                minLines: 8,
                maxLines: 14,
                decoration: deco(c, c.t('hint')),
              ),
              const SizedBox(height: 12),
              Text(c.t('category'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final k in cats) ChoiceChip(label: Text(c.t('cat_$k')), selected: _cat == k, onSelected: (_) => setState(() => _cat = k)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                OutlinedButton.icon(onPressed: _busy ? null : () => _pickMedia(false), icon: const Icon(Icons.image_outlined), label: const Text('صورة')),
                const SizedBox(width: 8),
                OutlinedButton.icon(onPressed: _busy ? null : () => _pickMedia(true), icon: const Icon(Icons.video_library_outlined), label: const Text('فيديو')),
                if (_media != null) IconButton(onPressed: () => setState(() { _media = null; _mediaType = null; }), icon: const Icon(Icons.close_rounded)),
              ]),
              if (_media != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('تم اختيار ${_media!.name}', maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.visibility_off_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(c.t('confirm_pub_msg'), style: TextStyle(color: c.cs.onSurface.withAlpha(170)))),
              ]),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _publish,
                child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(c.t('publish')),
              ),
            ]),
          ),
        ),
      );
}


class _PostMedia extends StatefulWidget {
  final String url, type;
  const _PostMedia({required this.url, required this.type});
  @override
  State<_PostMedia> createState() => _PostMediaState();
}
class _PostMediaState extends State<_PostMedia> {
  VideoPlayerController? _video;
  @override
  void initState() { super.initState(); if (widget.type == 'video') { _video = VideoPlayerController.networkUrl(Uri.parse(widget.url))..initialize().then((_) { if (mounted) setState(() {}); }); } }
  @override
  void dispose() { _video?.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    if (widget.type != 'video') return ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(widget.url, width: double.infinity, fit: BoxFit.cover,
      loadingBuilder: (_, child, p) => p == null ? child : const SizedBox(height: 180, child: Center(child: CircularProgressIndicator())),
      errorBuilder: (_, __, ___) => const SizedBox(height: 120, child: Center(child: Icon(Icons.broken_image_outlined)))));
    final v = _video;
    if (v == null || !v.value.isInitialized) return const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()));
    return ClipRRect(borderRadius: BorderRadius.circular(16), child: Stack(alignment: Alignment.center, children: [
      AspectRatio(aspectRatio: v.value.aspectRatio, child: VideoPlayer(v)),
      IconButton.filled(onPressed: () { setState(() { v.value.isPlaying ? v.pause() : v.play(); }); }, icon: Icon(v.value.isPlaying ? Icons.pause : Icons.play_arrow, size: 34)),
    ]));
  }
}
