import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../feed/widgets/post_card.dart';
import '../post/create_post_page.dart';
import 'group_members_page.dart';
import 'group_requests_page.dart';

class GroupDetailPage extends StatefulWidget {
  const GroupDetailPage({super.key, required this.groupId});

  final String groupId;

  @override
  State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  final PagedListController _posts = PagedListController();
  GroupModel? _group;
  bool _loading = true;
  bool _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final group = await GroupRepo.byId(widget.groupId);
      if (!mounted) return;
      setState(() {
        _group = group;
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

  Future<void> _join() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final res = await GroupRepo.join(widget.groupId);
      await _load();
      if (!mounted) return;
      toast(context, res == 'requested' ? context.tr('requestSent') : context.tr('join'));
      if (res == 'joined') _posts.reload();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    final ok = await confirmDialog(context, title: context.tr('leaveGroup'));
    if (!ok || !mounted) return;
    try {
      await GroupRepo.leave(widget.groupId);
      await _load();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: context.tr('deleteGroup'),
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await GroupRepo.delete(widget.groupId);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  Future<void> _newPost() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CreatePostPage(
          groupId: widget.groupId,
          groupName: _group?.name,
        ),
      ),
    );
    if (created == true) _posts.reload();
  }

  @override
  Widget build(BuildContext context) {
    final group = _group;
    return GradientScaffold(
      appBar: AppBar(
        title: Text(group?.name ?? context.tr('groups')),
        actions: [
          if (group != null && group.isAdmin)
            PopupMenuButton<String>(
              color: AppColors.surfaceAlt,
              onSelected: (v) async {
                switch (v) {
                  case 'members':
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupMembersPage(
                          groupId: widget.groupId,
                          canManage: group.isAdmin,
                        ),
                      ),
                    );
                    break;
                  case 'requests':
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupRequestsPage(groupId: widget.groupId),
                      ),
                    );
                    break;
                  case 'delete':
                    await _delete();
                    break;
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(value: 'members', child: Text(ctx.tr('members'))),
                PopupMenuItem(
                    value: 'requests', child: Text(ctx.tr('joinRequests'))),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(ctx.tr('deleteGroup'),
                      style: const TextStyle(color: AppColors.danger)),
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: group != null && group.isMember
          ? FloatingActionButton(
              onPressed: _newPost,
              backgroundColor: AppColors.violet,
              child: const Icon(Icons.edit_rounded, color: Colors.white),
            )
          : null,
      child: _loading
          ? const LoadingState()
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : group == null
                  ? EmptyState(
                      icon: Icons.groups_outlined, title: context.tr('empty'))
                  : _buildBody(group),
    );
  }

  Widget _buildBody(GroupModel group) {
    final canSeePosts = !group.isPrivate || group.isMember;
    return PagedList<Post>(
      controller: _posts,
      header: _header(group),
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 110),
      pageSize: 10,
      emptyIcon: Icons.article_outlined,
      emptyTitle: canSeePosts ? context.tr('noPostsYet') : context.tr('privateGroup'),
      emptySubtitle: canSeePosts ? null : context.tr('join'),
      loader: (offset, limit) async {
        if (!canSeePosts) return <Post>[];
        return PostRepo.feed(groupId: group.id, offset: offset, limit: limit);
      },
      itemBuilder: (context, p) => PostCard(post: p),
    );
  }

  Widget _header(GroupModel group) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: AppColors.brandWide,
                  image: group.avatarUrl == null
                      ? null
                      : DecorationImage(
                          image: NetworkImage(group.avatarUrl!),
                          fit: BoxFit.cover,
                        ),
                ),
                child: group.avatarUrl == null
                    ? const Icon(Icons.groups_rounded, color: Colors.white, size: 30)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: const TextStyle(
                          fontSize: 16.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${group.memberCount} ${context.tr('members')}',
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.muted),
                        ),
                        if (group.isPrivate) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.lock_rounded,
                              size: 12, color: AppColors.muted),
                          const SizedBox(width: 3),
                          Text(
                            context.tr('privateGroup'),
                            style: const TextStyle(
                                fontSize: 10.5, color: AppColors.muted),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${context.tr('joinDate')} ${fullDate(group.createdAt)}',
                      style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (group.description.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              group.description,
              style: const TextStyle(fontSize: 12.8, height: 1.6, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 14),
          if (group.isMember)
            Row(
              children: [
                Expanded(
                  child: GhostButton(
                    label: group.isAdmin
                        ? context.tr('members')
                        : context.tr('leaveGroup'),
                    icon: group.isAdmin
                        ? Icons.people_outline_rounded
                        : Icons.logout_rounded,
                    onPressed: () async {
                      if (group.isAdmin) {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GroupMembersPage(
                              groupId: group.id,
                              canManage: true,
                            ),
                          ),
                        );
                      } else {
                        await _leave();
                      }
                    },
                  ),
                ),
                if (group.isAdmin)
                  Expanded(
                    child: GhostButton(
                      label: context.tr('joinRequests'),
                      icon: Icons.person_add_alt_1_rounded,
                      color: AppColors.violet,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GroupRequestsPage(groupId: group.id),
                        ),
                      ),
                    ),
                  ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: group.hasPendingRequest
                    ? context.tr('requestPending')
                    : context.tr('join'),
                loading: _busy,
                height: 46,
                onPressed: group.hasPendingRequest ? null : _join,
              ),
            ),
        ],
      ),
    );
  }
}
