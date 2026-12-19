import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../profile/profile_page.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final TextEditingController _search = TextEditingController();
  List<Profile> _users = [];
  bool _loading = true;
  Object? _error;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final users = await AdminRepo.users(q: _q, limit: 60);
      if (!mounted) return;
      setState(() {
        _users = users;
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

  Future<void> _ban(Profile p) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(p.isBanned ? ctx.tr('unban') : ctx.tr('banUser')),
        content: p.isBanned
            ? null
            : TextField(
                controller: reasonCtrl,
                decoration: InputDecoration(hintText: ctx.tr('reportReason')),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              ctx.tr('confirm'),
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AdminRepo.setBan(p.id, !p.isBanned,
          reason: reasonCtrl.text.isEmpty ? null : reasonCtrl.text);
      await _load();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  Future<void> _setRole(Profile p, String role) async {
    try {
      await AdminRepo.setRole(p.id, role);
      await _load();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('manageUsers'))),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (v) {
                _q = v;
                _load();
              },
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: context.tr('searchHint'),
                prefixIcon: const Icon(Icons.search_rounded, size: 19),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingState()
                : _error != null
                    ? ErrorStateView(error: _error!, onRetry: _load)
                    : _users.isEmpty
                        ? EmptyState(
                            icon: Icons.people_outline_rounded,
                            title: context.tr('noResults'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 30),
                            itemCount: _users.length,
                            itemBuilder: (context, i) {
                              final p = _users[i];
                              return GlassCard(
                                margin: const EdgeInsets.only(bottom: 8),
                                radius: 18,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                child: Row(
                                  children: [
                                    AppAvatar(
                                        url: p.avatarUrl,
                                        name: p.displayName,
                                        size: 38),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                ProfilePage(userId: p.id),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p.displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 12.8,
                                                  fontWeight: FontWeight.w700),
                                            ),
                                            Text(
                                              '@${p.username} · ${p.role}${p.isBanned ? ' · ${context.tr('banned')}' : ''}',
                                              style: const TextStyle(
                                                  fontSize: 10.4,
                                                  color: AppColors.muted),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      color: AppColors.surfaceAlt,
                                      onSelected: (v) {
                                        if (v == 'ban') {
                                          _ban(p);
                                        } else if (v.startsWith('role:')) {
                                          _setRole(p, v.split(':')[1]);
                                        }
                                      },
                                      itemBuilder: (ctx) => [
                                        PopupMenuItem(
                                          value: 'ban',
                                          child: Text(
                                            p.isBanned
                                                ? ctx.tr('unban')
                                                : ctx.tr('banUser'),
                                            style: TextStyle(
                                              color: p.isBanned
                                                  ? AppColors.success
                                                  : AppColors.danger,
                                            ),
                                          ),
                                        ),
                                        const PopupMenuDivider(),
                                        const PopupMenuItem(
                                          value: 'role:user',
                                          child: Text('user'),
                                        ),
                                        const PopupMenuItem(
                                          value: 'role:moderator',
                                          child: Text('moderator'),
                                        ),
                                        const PopupMenuItem(
                                          value: 'role:admin',
                                          child: Text('admin'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

class AdminPostsPage extends StatefulWidget {
  const AdminPostsPage({super.key});

  @override
  State<AdminPostsPage> createState() => _AdminPostsPageState();
}

class _AdminPostsPageState extends State<AdminPostsPage> {
  List<Post> _posts = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final posts = await AdminRepo.allPosts(limit: 60);
      if (!mounted) return;
      setState(() {
        _posts = posts;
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

  Future<void> _delete(Post p) async {
    final ok = await confirmDialog(context,
        title: context.tr('delete'), destructive: true);
    if (!ok || !mounted) return;
    try {
      await AdminRepo.deletePost(p.id);
      await _load();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('managePosts'))),
      child: _loading
          ? const LoadingState()
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : _posts.isEmpty
                  ? EmptyState(
                      icon: Icons.article_outlined, title: context.tr('empty'))
                  : RefreshIndicator(
                      color: AppColors.violet,
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 30),
                        itemCount: _posts.length,
                        itemBuilder: (context, i) {
                          final p = _posts[i];
                          return GlassCard(
                            margin: const EdgeInsets.only(bottom: 8),
                            radius: 18,
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      p.isAnonymous
                                          ? Icons.visibility_off_rounded
                                          : Icons.person_outline_rounded,
                                      size: 15,
                                      color: AppColors.muted,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${timeAgo(p.createdAt, ar: context.isAr)} · ${p.likeCount} ♥ · ${p.commentCount} 💬',
                                      style: const TextStyle(
                                          fontSize: 10.4, color: AppColors.muted),
                                    ),
                                    const Spacer(),
                                    popup(context, p),
                                  ],
                                ),
                                if (p.content.trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    p.content,
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12.8, height: 1.55),
                                  ),
                                ],
                                if (p.hasMedia)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      p.isVideo ? '🎬 ${context.tr('video')}' : '🖼️ ${context.tr('image')}',
                                      style: const TextStyle(
                                          fontSize: 11, color: AppColors.violet),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }

  Future<void> _hide(Post p) async {
    try {
      await AdminRepo.hidePost(p.id, true);
      await _load();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  Widget popup(BuildContext context, Post p) {
    return PopupMenuButton<String>(
      color: AppColors.surfaceAlt,
      onSelected: (v) {
        if (v == 'delete') {
          _delete(p);
        } else if (v == 'hide') {
          _hide(p);
        }
      },
      itemBuilder: (ctx) => [
        PopupMenuItem(value: 'hide', child: Text(ctx.tr('hidePost'))),
        PopupMenuItem(
          value: 'delete',
          child: Text(ctx.tr('delete'),
              style: const TextStyle(color: AppColors.danger)),
        ),
      ],
    );
  }
}

class AdminGroupsPage extends StatefulWidget {
  const AdminGroupsPage({super.key});

  @override
  State<AdminGroupsPage> createState() => _AdminGroupsPageState();
}

class _AdminGroupsPageState extends State<AdminGroupsPage> {
  List<GroupModel> _groups = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final groups = await GroupRepo.discover(limit: 60);
      if (!mounted) return;
      setState(() {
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

  Future<void> _delete(GroupModel g) async {
    final ok = await confirmDialog(context,
        title: context.tr('deleteGroup'), destructive: true);
    if (!ok || !mounted) return;
    try {
      await AdminRepo.deleteGroup(g.id);
      await _load();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('manageGroups'))),
      child: _loading
          ? const LoadingState()
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : _groups.isEmpty
                  ? EmptyState(
                      icon: Icons.groups_outlined, title: context.tr('empty'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 30),
                      itemCount: _groups.length,
                      itemBuilder: (context, i) {
                        final g = _groups[i];
                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          radius: 18,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      g.name,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      '${g.memberCount} ${context.tr('members')} · ${g.isPrivate ? context.tr('privateGroup') : context.tr('publicGroup')}',
                                      style: const TextStyle(
                                          fontSize: 10.5, color: AppColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => _delete(g),
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 19, color: AppColors.danger),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
