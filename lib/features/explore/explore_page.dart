import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';

import '../../data/models.dart';
import '../../data/repositories.dart';
import '../feed/widgets/post_card.dart';
import '../groups/group_detail_page.dart';
import '../profile/profile_page.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _search = TextEditingController();
  int _tab = 0;
  String _query = '';
  bool _loading = true;
  List<Post> _trending = [];
  List<Profile> _users = [];
  List<GroupModel> _groups = [];
  List<Post> _posts = [];
  Object? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    try {
      final trending = await PostRepo.trending(limit: 12);
      final users = await ProfileRepo.suggestions(limit: 8);
      final groups = await GroupRepo.discover(limit: 6);
      if (!mounted) return;
      setState(() {
        _trending = trending;
        _users = users;
        _groups = groups;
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

  Future<void> _runSearch(String q) async {
    setState(() {
      _query = q.trim();
      _loading = true;
      _error = null;
    });
    if (_query.isEmpty) {
      await _loadInitial();
      return;
    }
    try {
      final posts = await PostRepo.search(_query);
      final users = await ProfileRepo.search(_query);
      final groups = await GroupRepo.discover(q: _query);
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _users = users;
        _groups = groups;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: _runSearch,
            style: const TextStyle(fontSize: 13.5),
            decoration: InputDecoration(
              hintText: context.tr('searchHint'),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _search.clear();
                        _runSearch('');
                      },
                    ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
        CategoryChips(
          labels: [
            context.tr('searchPosts'),
            context.tr('searchUsers'),
            context.tr('searchGroups'),
          ],
          selected: _tab,
          onSelect: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: 8),
        Expanded(child: _content()),
      ],
    );
  }

  Widget _content() {
    if (_loading) return const LoadingState();
    if (_error != null) {
      return ErrorStateView(error: _error!, onRetry: () => _runSearch(_query));
    }

    final searching = _query.isNotEmpty;

    if (_tab == 0) {
      final list = searching ? _posts : _trending;
      if (list.isEmpty) {
        return EmptyState(
          icon: Icons.article_outlined,
          title: context.tr('noResults'),
        );
      }
      return RefreshIndicator(
        color: AppColors.violet,
        onRefresh: () => _runSearch(_query),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 110),
          itemCount: list.length,
          itemBuilder: (context, i) => PostCard(post: list[i]),
        ),
      );
    }

    if (_tab == 1) {
      if (_users.isEmpty) {
        return EmptyState(
          icon: Icons.person_search_rounded,
          title: context.tr('noResults'),
        );
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 110),
        children: [
          SectionTitle(searching ? context.tr('searchUsers') : context.tr('suggestedUsers')),
          for (final u in _users) _UserTile(profile: u),
        ],
      );
    }

    if (_groups.isEmpty) {
      return EmptyState(
        icon: Icons.groups_outlined,
        title: context.tr('noResults'),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 110),
      children: [
        SectionTitle(searching ? context.tr('searchGroups') : context.tr('suggestedGroups')),
        for (final g in _groups) GroupTile(group: g),
      ],
    );
  }
}

class _UserTile extends StatelessWidget {
  final Profile profile;
  const _UserTile({required this.profile});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      radius: 18,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProfilePage(userId: profile.id)),
      ),
      child: Row(
        children: [
          AppAvatar(url: profile.avatarUrl, name: profile.displayName, size: 42),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.2, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '@${profile.username} · ${profile.followersCount} ${context.tr('followers')}',
                  style: const TextStyle(fontSize: 10.8, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.muted),
        ],
      ),
    );
  }
}

class GroupTile extends StatelessWidget {
  final GroupModel group;
  const GroupTile({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      radius: 18,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => GroupDetailPage(groupId: group.id)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: group.avatarUrl == null ? AppColors.brand : null,
              image: group.avatarUrl == null
                  ? null
                  : DecorationImage(
                      image: NetworkImage(group.avatarUrl!),
                      fit: BoxFit.cover,
                    ),
            ),
            child: group.avatarUrl == null
                ? const Icon(Icons.groups_rounded, color: Colors.white, size: 22)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        group.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13.2, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (group.isPrivate) ...[
                      const SizedBox(width: 5),
                      const Icon(Icons.lock_rounded, size: 12, color: AppColors.muted),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${group.memberCount} ${context.tr('members')}${group.description.isEmpty ? '' : ' · ${group.description}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.8, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (group.myRole != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.16),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                context.tr('member'),
                style: const TextStyle(fontSize: 9.5, color: AppColors.success),
              ),
            ),
          const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.muted),
        ],
      ),
    );
  }
}
