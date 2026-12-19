import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../feed/widgets/media_block.dart';
import 'stories_bar.dart';

class StoryViewerPage extends StatefulWidget {
  const StoryViewerPage({
    super.key,
    required this.stories,
    this.initialIndex = 0,
    this.isMine = false,
  });

  final List<Story> stories;
  final int initialIndex;
  final bool isMine;

  @override
  State<StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends State<StoryViewerPage> {
  final PageController _pages = PageController();
  Timer? _timer;
  late int _index = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 6), _next);
    if (!widget.isMine && widget.stories.isNotEmpty) {
      StoryRepo.markViewed(widget.stories[_index].id).catchError((_) {});
    }
  }

  void _next() {
    if (_index >= widget.stories.length - 1) {
      Navigator.pop(context);
      return;
    }
    setState(() => _index++);
    _pages.animateToPage(
      _index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
    _start();
  }

  void _prev() {
    if (_index == 0) {
      Navigator.pop(context);
      return;
    }
    setState(() => _index--);
    _pages.animateToPage(
      _index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
    _start();
  }

  Future<void> _deleteCurrent() async {
    final ok = await confirmDialog(
      context,
      title: context.tr('deleteStory'),
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await StoryRepo.delete(widget.stories[_index].id);
      if (!mounted) return;
      StoriesBar.refreshSignal.value++;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[_index];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.stories.length,
            onPageChanged: (i) {
              setState(() => _index = i);
              _start();
            },
            itemBuilder: (context, i) {
              final s = widget.stories[i];
              return Center(
                child: MediaBlock(
                  url: s.mediaUrl,
                  isVideo: s.isVideo,
                  aspectRatio: 9 / 14,
                  fit: BoxFit.contain,
                  radius: 0,
                ),
              );
            },
          ),
          Positioned.fill(
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _prev,
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _next,
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      for (var i = 0; i < widget.stories.length; i++)
                        Expanded(
                          child: Container(
                            height: 3,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: i <= _index ? Colors.white : Colors.white24,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 0),
                  child: Row(
                    children: [
                      AppAvatar(
                        url: widget.isMine ? null : story.authorAvatarUrl,
                        name: widget.isMine
                            ? context.tr('yourStory')
                            : story.authorDisplayName,
                        size: 34,
                        ring: false,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          widget.isMine ? context.tr('yourStory') : story.authorDisplayName,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (widget.isMine)
                        IconButton(
                          onPressed: _deleteCurrent,
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: Colors.white70, size: 21),
                        ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (story.caption.trim().isNotEmpty)
                        Text(
                          story.caption,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            height: 1.5,
                            shadows: [Shadow(blurRadius: 12, color: Colors.black54)],
                          ),
                        ),
                      if (widget.isMine) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.visibility_rounded,
                                size: 15, color: Colors.white70),
                            const SizedBox(width: 5),
                            Text(
                              '${story.viewCount} ${context.tr('storyViews')}',
                              style: const TextStyle(fontSize: 12, color: Colors.white70),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
