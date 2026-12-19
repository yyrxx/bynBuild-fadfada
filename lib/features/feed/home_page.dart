import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';
import '../../data/interaction_cache.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../feed/widgets/post_card.dart';
import '../stories/stories_bar.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  /// Bumped by the shell after a post is published.
  static final ValueNotifier<int> refreshSignal = ValueNotifier<int>(0);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with AutomaticKeepAliveClientMixin {
  final PagedListController _controller = PagedListController();
  bool _following = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    HomePage.refreshSignal.addListener(_reload);
  }

  @override
  void dispose() {
    HomePage.refreshSignal.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    _controller.reload();
    StoriesBar.refreshSignal.value++;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: AppColors.brandWide,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.forum_rounded, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Text(
                context.tr('appName'),
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              _FeedToggle(
                following: _following,
                onChanged: (v) => setState(() => _following = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: PagedList<Post>(
            key: ValueKey(_following),
            controller: _controller,
            header: const StoriesBar(),
            pageSize: 10,
            emptyIcon: Icons.forum_outlined,
            emptyTitle: context.tr('noPostsYet'),
            emptySubtitle: context.tr('beFirst'),
            loader: (offset, limit) async {
              final posts = await PostRepo.feed(
                offset: offset,
                limit: limit,
                followingOnly: _following,
              );
              await InteractionCache.prime(posts.map((p) => p.id).toList());
              return posts;
            },
            itemBuilder: (context, post) => PostCard(
              post: post,
              onDeleted: () => _controller.reload(),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedToggle extends StatelessWidget {
  final bool following;
  final ValueChanged<bool> onChanged;

  const _FeedToggle({required this.following, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          _tab(context, context.tr('home'), !following, () => onChanged(false)),
          _tab(context, context.tr('following'), following, () => onChanged(true)),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, String label, bool active, VoidCallback tap) {
    return GestureDetector(
      onTap: tap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: active ? AppColors.brand : null,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.muted,
          ),
        ),
      ),
    );
  }
}
