
import 'package:video_player/video_player.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core.dart';
import 'posts.dart';

const mediaBucket = 'fadfada-media';

Future<String> uploadSocialMedia(XFile file, String folder) async {
  final uid = db.auth.currentUser!.id;
  final ext = file.name.contains('.')
      ? file.name.split('.').last.toLowerCase()
      : 'jpg';
  final path = '$uid/$folder/${DateTime.now().microsecondsSinceEpoch}.$ext';

  await db.storage.from(mediaBucket).uploadBinary(
    path,
    await file.readAsBytes(),
    fileOptions: FileOptions(contentType: file.mimeType, upsert: false),
  );

  return db.storage.from(mediaBucket).getPublicUrl(path);
}

class StoryStrip extends StatefulWidget {
  const StoryStrip({super.key});

  @override
  State<StoryStrip> createState() => _StoryStripState();
}

class _StoryStripState extends State<StoryStrip> {
  List<Map<String, dynamic>> _stories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    refreshTick.addListener(_load);
  }

  @override
  void dispose() {
    refreshTick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await db
          .from('stories')
          .select(
              'id,user_id,media_url,media_type,caption,created_at,expires_at')
          .gt('expires_at', DateTime.now().toUtc().toIso8601String())
          .order('created_at', ascending: false)
          .limit(40);

      if (mounted) {
        setState(() {
          _stories = List<Map<String, dynamic>>.from(rows);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final choice = await showModalBottomSheet<bool>(
      context: context,
      builder: (d) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: const Text('ستوري صورة'),
              onTap: () => Navigator.pop(d, false),
            ),
            ListTile(
              leading: const Icon(Icons.video_library_outlined),
              title: const Text('ستوري فيديو'),
              onTap: () => Navigator.pop(d, true),
            ),
          ],
        ),
      ),
    );

    if (choice == null) return;

    final picker = ImagePicker();
    final file = choice
        ? await picker.pickVideo(
            source: ImageSource.gallery,
            maxDuration: const Duration(seconds: 45),
          )
        : await picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
          );

    if (file == null || !mounted) return;

    try {
      final url = await uploadSocialMedia(file, 'stories');

      await db.from('stories').insert({
        'user_id': db.auth.currentUser!.id,
        'media_url': url,
        'media_type': choice ? 'video' : 'image',
        'expires_at': DateTime.now()
            .toUtc()
            .add(const Duration(hours: 24))
            .toIso8601String(),
      });

      await _load();

      if (mounted) {
        toast(context, 'تمت إضافة الستوري لمدة 24 ساعة');
      }
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 112,
        child: _loading
            ? const Center(child: LinearProgressIndicator())
            : ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  _StoryBubble(
                    label: 'ستوريتك',
                    add: true,
                    onTap: _add,
                  ),
                  for (final s in _stories)
                    _StoryBubble(
                      label: '${s['user_id']}'.substring(0, 6),
                      image: s['media_type'] == 'image'
                          ? s['media_url'] as String?
                          : null,
                      isVideo: s['media_type'] == 'video',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StoryViewer(story: s),
                        ),
                      ),
                    ),
                ],
              ),
      );
}

class _StoryBubble extends StatelessWidget {
  final String label;
  final String? image;
  final bool add;
  final bool isVideo;
  final VoidCallback onTap;

  const _StoryBubble({
    required this.label,
    required this.onTap,
    this.image,
    this.add = false,
    this.isVideo = false,
  });

  @override
  Widget build(BuildContext c) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 76,
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF9C65FF),
                      Color(0xFF29B6F6),
                    ],
                  ),
                ),
                child: CircleAvatar(
                  backgroundColor: const Color(0xFF201A4B),
                  backgroundImage:
                      image == null ? null : NetworkImage(image!),
                  child: image != null
                      ? null
                      : Icon(
                          add
                              ? Icons.add_rounded
                              : isVideo
                                  ? Icons.play_circle_fill_rounded
                                  : Icons.person_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      );
}

class StoryViewer extends StatelessWidget {
  final Map<String, dynamic> story;

  const StoryViewer({super.key, required this.story});

  @override
  Widget build(BuildContext c) {
    final url = '${story['media_url']}';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('فضفضة | Story'),
      ),
      body: Center(
        child: story['media_type'] == 'video'
            ? _StoryVideo(url: url)
            : InteractiveViewer(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, p) => p == null
                      ? child
                      : const CircularProgressIndicator(),
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
      ),
    );
  }
}

class GroupsTab extends StatefulWidget {
  const GroupsTab({super.key});

  @override
  State<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends State<GroupsTab> {
  List<Map<String, dynamic>> _groups = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await db
          .from('groups')
          .select()
          .order('created_at', ascending: false)
          .limit(60);

      if (mounted) {
        setState(() {
          _groups = List<Map<String, dynamic>>.from(rows);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        toast(context, errText(context, e));
      }
    }
  }

  Future<void> _create() async {
    final name = TextEditingController();
    final desc = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('إنشاء كروب'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              maxLength: 48,
              decoration:
                  const InputDecoration(labelText: 'اسم الكروب'),
            ),
            TextField(
              controller: desc,
              maxLength: 300,
              decoration: const InputDecoration(labelText: 'الوصف'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('إنشاء'),
          ),
        ],
      ),
    );

    if (ok != true || name.text.trim().length < 3) return;

    try {
      await db.from('groups').insert({
        'owner_id': db.auth.currentUser!.id,
        'name': name.text.trim(),
        'description': desc.text.trim(),
      });

      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    } finally {
      name.dispose();
      desc.dispose();
    }
  }

  Future<void> _join(Map<String, dynamic> g) async {
    try {
      await db.from('group_members').upsert({
        'group_id': g['id'],
        'user_id': db.auth.currentUser!.id,
        'role': 'member',
        'status':
            g['is_private'] == true ? 'pending' : 'active',
      });

      if (!mounted) return;

      if (g['is_private'] == true) {
        toast(context, 'تم إرسال طلب الانضمام');
      } else {
        toast(context, 'انضمّيت للكروب');
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GroupDetailPage(group: g),
          ),
        );
      }
    } catch (e) {
      if (mounted) toast(context, errText(context, e));
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: bar(
          c,
          'الكروبات',
          actions: [
            IconButton(
              onPressed: _create,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        body: Bg(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _groups.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 130),
                            Center(
                              child: Text(
                                'ماكو كروبات حالياً، أنشئ أول كروب!',
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding:
                              const EdgeInsets.only(bottom: 90),
                          itemCount: _groups.length,
                          itemBuilder: (_, i) {
                            final g = _groups[i];

                            return Glass(
                              onTap: () =>
                                  g['owner_id'] ==
                                          db.auth.currentUser!.id
                                      ? Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                GroupDetailPage(
                                                    group: g),
                                          ),
                                        )
                                      : _join(g),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor:
                                        c.cs.primaryContainer,
                                    child: const Icon(
                                        Icons.groups_rounded),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${g['name']}',
                                          style: const TextStyle(
                                            fontWeight:
                                                FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '${g['description'] ?? ''}',
                                          maxLines: 2,
                                          overflow:
                                              TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: c.cs.onSurface
                                                .withAlpha(170),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    g['is_private'] == true
                                        ? Icons.lock_outline
                                        : Icons.group_add_outlined,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
        ),
      );
}

class _StoryVideo extends StatefulWidget {
  final String url;

  const _StoryVideo({required this.url});

  @override
  State<_StoryVideo> createState() => _StoryVideoState();
}

class _StoryVideoState extends State<_StoryVideo> {
  VideoPlayerController? _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final controller =
        VideoPlayerController.networkUrl(Uri.parse(widget.url));

    _controller = controller;

    try {
      await controller.initialize();

      if (!mounted) {
        controller.dispose();
        return;
      }

      await controller.setLooping(true);
      await controller.play();

      if (mounted) {
        setState(() {
          _loading = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'تعذّر تحميل الفيديو';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    if (_loading) {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Colors.white),
          SizedBox(height: 12),
          Text(
            'جاري تحميل الفيديو...',
            style: TextStyle(color: Colors.white),
          ),
        ],
      );
    }

    if (_error != null || _controller == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.white,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            _error ?? 'حدث خطأ',
            style: const TextStyle(color: Colors.white),
          ),
        ],
      );
    }

    final v = _controller!;

    return GestureDetector(
      onTap: () async {
        if (v.value.isPlaying) {
          await v.pause();
        } else {
          await v.play();
        }
        if (mounted) setState(() {});
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: v.value.aspectRatio,
            child: VideoPlayer(v),
          ),
          if (!v.value.isPlaying)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 42,
              ),
            ),
        ],
      ),
    );
  }
}

class GroupDetailPage extends StatelessWidget {
  final Map<String, dynamic> group;

  const GroupDetailPage({super.key, required this.group});

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: bar(c, '${group['name']}'),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            final ok = await Navigator.push<bool>(
              c,
              MaterialPageRoute(
                builder: (_) => ComposePage(
                  groupId: '${group['id']}',
                ),
              ),
            );

            if (ok == true) refreshTick.value++;
          },
          icon: const Icon(Icons.edit_rounded),
          label: const Text('منشور للكروب'),
        ),
        body: Bg(
          child: Column(
            children: [
              Glass(
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 25,
                      child: Icon(Icons.groups_rounded),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${group['name']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                          Text(
                            '${group['description'] ?? ''}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PostFeed(groupId: '${group['id']}'),
              ),
            ],
          ),
        ),
      );
}
