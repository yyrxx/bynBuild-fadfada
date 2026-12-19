import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';
import '../../core/widgets/report_sheet.dart';
import '../../data/db.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../feed/widgets/post_card.dart';
import '../post/create_post_page.dart';
import '../settings/settings_page.dart';
import 'edit_profile_page.dart';
import 'follow_list_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.userId});

  final String? userId;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final PagedListController _list = PagedListController();
  Profile? _profile;
  bool _loading = true;
  bool _following = false;
  bool _blocked = false;
  bool _busy = false;
  int _tab = 0;
  Object? _error;

  bool get _isMe => widget.userId == null || widget.userId == currentUserId;
  String get _id => widget.userId ?? currentUserId ?? '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await ProfileRepo.byId(_id);
      var following = false;
      var blocked = false;
      if (!_isMe) {
        following = await SocialRepo.isFollowing(_id);
        blocked = await SocialRepo.isBlocked(_id);
      }
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _following = following;
        _blocked = blocked;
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

  Future<void> _toggleFollow() async {
    if (_busy || _profile == null) return;
    setState(() => _busy = true);
    final next = !_following;
    setState(() {
      _following = next;
      _profile = Profile(
        id: _profile!.id,
        username: _profile!.username,
        displayName: _profile!.displayName,
        bio: _profile!.bio,
        avatarUrl: _profile!.avatarUrl,
        coverUrl: _profile!.coverUrl,
        role: _profile!.role,
        isBanned: _profile!.isBanned,
        bannedReason: _profile!.bannedReason,
        showFollowers: _profile!.showFollowers,
        showFollowing: _profile!.showFollowing,
        showGroups: _profile!.showGroups,
        anonymousByDefault: _profile!.anonymousByDefault,
        locale: _profile!.locale,
        followersCount:
            (_profile!.followersCount + (next ? 1 : -1)).clamp(0, 1 << 30).toInt(),
        followingCount: _profile!.followingCount,
        postsCount: _profile!.postsCount,
        createdAt: _profile!.createdAt,
      );
    });
    try {
      if (next) {
        await SocialRepo.follow(_id);
      } else {
        await SocialRepo.unfollow(_id);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _following = !next);
      toastError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newPost() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreatePostPage()),
    );
    if (created == true) _list.reload();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <String>[
      context.tr('posts'),
      context.tr('photos'),
      context.tr('videos'),
      if (_isMe) context.tr('anonymousPosts'),
    ];

    return GradientScaffold(
      appBar: AppBar(
        title: Text(_profile?.displayName ?? context.tr('profile')),
        actions: [
          if (_isMe)
            IconButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              ),
              icon: const Icon(Icons.settings_outlined, size: 21),
            ),
        ],
      ),
      floatingActionButton: _isMe
          ? FloatingActionButton(
              backgroundColor: AppColors.violet,
              onPressed: _newPost,
              child: const Icon(Icons.edit_rounded, color: Colors.white),
            )
          : null,
      child: _loading
          ? const LoadingState()
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : _profile == null
                  ? EmptyState(
                      icon: Icons.person_off_outlined, title: context.tr('empty'))
                  : Column(
                      children: [
                        SizedBox(
                          height: 42,
                          child: CategoryChips(
                            labels: tabs,
                            selected: _tab,
                            onSelect: (i) => setState(() => _tab = i),
                          ),
                        ),
                        Expanded(
                          child: PagedList<Post>(
                            key: ValueKey('profile-$_tab'),
                            controller: _list,
                            header: _header(_profile!),
                            pageSize: 10,
                            emptyIcon: Icons.article_outlined,
                            emptyTitle: context.tr('noPostsYet'),
                            loader: (offset, limit) async {
                              if (_tab == 3) {
                                return offset == 0
                                    ? await PostRepo.myAnonymousPosts()
                                    : <Post>[];
                              }
                              return PostRepo.feed(
                                authorId: _id,
                                offset: offset,
                                limit: limit,
                                mediaType: _tab == 1
                                    ? 'image'
                                    : _tab == 2
                                        ? 'video'
                                        : null,
                              );
                            },
                            itemBuilder: (context, p) => PostCard(
                              post: p,
                              canManage: _isMe,
                              onDeleted: () => _list.reload(),
                            ),
                          ),
                        ),
                      ],
                    ),
    );
  }

  Widget _header(Profile p) {
    return Column(
      children: [
        GlassCard(
          radius: 24,
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            children: [
              SizedBox(
                height: 118,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      height: 100,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius:
                            const BorderRadius.vertical(top: Radius.circular(24)),
                        gradient: AppColors.brandWide,
                        image: p.coverUrl == null
                            ? null
                            : DecorationImage(
                                image: NetworkImage(p.coverUrl!),
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 16,
                      child: AppAvatar(
                        url: p.avatarUrl,
                        name: p.displayName,
                        size: 74,
                      ),
                    ),
                    Positioned(
                      bottom: 12,
                      right: 14,
                      child: Text(
                        '${context.tr('joinDate')} ${fullDate(p.createdAt)}',
                        style: const TextStyle(fontSize: 10, color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (p.isAdmin) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.blue.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              p.isSuperAdmin
                                  ? context.tr('admin')
                                  : context.tr('moderator'),
                              style: const TextStyle(
                                  fontSize: 9, color: AppColors.sky),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${p.username}',
                      style: const TextStyle(fontSize: 11.8, color: AppColors.muted),
                    ),
                    if (p.bio.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        p.bio,
                        style: const TextStyle(fontSize: 12.6, height: 1.6),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _stat(context.tr('posts'), compactNumber(p.postsCount)),
                        _stat(
                          context.tr('followers'),
                          p.showFollowers || _isMe
                              ? compactNumber(p.followersCount)
                              : '—',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FollowListPage(
                                userId: _id,
                                showFollowers: true,
                              ),
                            ),
                          ),
                        ),
                        _stat(
                          context.tr('following'),
                          p.showFollowing || _isMe
                              ? compactNumber(p.followingCount)
                              : '—',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FollowListPage(
                                userId: _id,
                                showFollowers: false,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_isMe)
                      Row(
                        children: [
                          Expanded(
                            child: PrimaryButton(
                              label: context.tr('editProfile'),
                              icon: Icons.edit_outlined,
                              height: 44,
                              onPressed: () async {
                                final updated = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfilePage(),
                                  ),
                                );
                                if (updated == true) {
                                  await context.read<AuthController>().refresh();
                                  _load();
                                }
                              },
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: PrimaryButton(
                              label: _following
                                  ? context.tr('unfollow')
                                  : context.tr('follow'),
                              icon: _following
                                  ? Icons.person_remove_outlined
                                  : Icons.person_add_alt_1_outlined,
                              height: 44,
                              loading: _busy,
                              onPressed: _blocked ? null : _toggleFollow,
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleGlassButton(
                            icon: Icons.more_horiz_rounded,
                            onPressed: () => showUserActions(
                              context,
                              userId: _id,
                              username: p.username,
                              isBlocked: _blocked,
                              onChanged: _load,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_blocked)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.danger.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.block_rounded, size: 16, color: AppColors.danger),
                const SizedBox(width: 8),
                Text(context.tr('blocked'),
                    style: const TextStyle(fontSize: 12, color: AppColors.danger)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _stat(String label, String value, {VoidCallback? onTap}) {
    final child = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
        ),
      ],
    );
    return Expanded(
      child: onTap == null
          ? child
          : GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: child),
    );
  }
}
