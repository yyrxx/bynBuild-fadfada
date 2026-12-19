import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'create_story_page.dart';
import 'story_viewer.dart';

class StoriesBar extends StatefulWidget {
  const StoriesBar({super.key});

  static final ValueNotifier<int> refreshSignal = ValueNotifier<int>(0);

  @override
  State<StoriesBar> createState() => _StoriesBarState();
}

class _StoriesBarState extends State<StoriesBar> {
  List<Story> _mine = [];
  List<Story> _others = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    StoriesBar.refreshSignal.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    StoriesBar.refreshSignal.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final mine = await StoryRepo.mine();
      final others = await StoryRepo.active();
      if (!mounted) return;
      setState(() {
        _mine = mine;
        _others = others;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreate() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreateStoryPage()),
    );
    if (created == true) _load();
  }

  Map<String, List<Story>> get _grouped {
    final map = <String, List<Story>>{};
    for (final s in _others) {
      map.putIfAbsent(s.authorId, () => []).add(s);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthController>().profile;
    final grouped = _grouped;

    return SizedBox(
      height: 106,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        children: [
          _MyStoryCard(
            avatarUrl: me?.avatarUrl,
            name: me?.displayName,
            hasStory: _mine.isNotEmpty,
            loading: _loading,
            onOpen: () {
              if (_mine.isEmpty) {
                _openCreate();
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StoryViewerPage(stories: _mine, isMine: true),
                  ),
                );
              }
            },
            onAdd: _openCreate,
          ),
          for (final entry in grouped.entries)
            _StoryCircle(
              story: entry.value.first,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StoryViewerPage(stories: entry.value),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _MyStoryCard extends StatelessWidget {
  final String? avatarUrl;
  final String? name;
  final bool hasStory;
  final bool loading;
  final VoidCallback onOpen;
  final VoidCallback onAdd;

  const _MyStoryCard({
    required this.avatarUrl,
    required this.name,
    required this.hasStory,
    required this.loading,
    required this.onOpen,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 66,
            height: 66,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  onTap: loading ? null : onOpen,
                  child: AppAvatar(
                    url: avatarUrl,
                    name: name,
                    size: 62,
                    ring: hasStory,
                  ),
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: GestureDetector(
                    onTap: onAdd,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        gradient: AppColors.brand,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.bg, width: 2),
                      ),
                      child: const Icon(Icons.add_rounded, size: 13, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 72,
            child: Text(
              context.tr('yourStory'),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryCircle extends StatelessWidget {
  final Story story;
  final VoidCallback onTap;

  const _StoryCircle({required this.story, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppAvatar(
              url: story.authorAvatarUrl,
              name: story.authorDisplayName,
              size: 62,
              ring: true,
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 72,
              child: Text(
                story.authorDisplayName,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
