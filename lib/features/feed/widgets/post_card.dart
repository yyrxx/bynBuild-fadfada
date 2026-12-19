import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/report_sheet.dart';
import '../../../data/db.dart';
import '../../../data/interaction_cache.dart';
import '../../../data/models.dart';
import '../../../data/repositories.dart';
import '../../post/post_detail_page.dart';
import '../../profile/profile_page.dart';
import 'media_block.dart';

class PostCard extends StatefulWidget {
  final Post post;
  final bool canManage;
  final bool compact;
  final VoidCallback? onDeleted;
  final VoidCallback? onChanged;

  const PostCard({
    super.key,
    required this.post,
    this.canManage = false,
    this.compact = false,
    this.onDeleted,
    this.onChanged,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late bool _liked = InteractionCache.liked.contains(widget.post.id);
  late bool _saved = InteractionCache.saved.contains(widget.post.id);
  late int _likes = widget.post.likeCount;
  late int _comments = widget.post.commentCount;
  bool _busy = false;

  bool get _mine => widget.post.authorId != null && widget.post.authorId == currentUserId;
  bool get _canDelete => widget.canManage || _mine;

  Future<void> _toggleLike() async {
    if (_busy) return;
    final next = !_liked;
    setState(() {
      _busy = true;
      _liked = next;
      final delta = _likes + (next ? 1 : -1);
      _likes = delta < 0 ? 0 : delta;
    });
    if (next) {
      InteractionCache.liked.add(widget.post.id);
    } else {
      InteractionCache.liked.remove(widget.post.id);
    }
    try {
      await SocialRepo.likePost(widget.post.id, next);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _liked = !next;
        final back = _likes + (next ? -1 : 1);
        _likes = back < 0 ? 0 : back;
      });
      toastError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleSave() async {
    final next = !_saved;
    setState(() => _saved = next);
    if (next) {
      InteractionCache.saved.add(widget.post.id);
    } else {
      InteractionCache.saved.remove(widget.post.id);
    }
    try {
      await SocialRepo.savePost(widget.post.id, next);
      if (!mounted) return;
      toast(context, next ? context.tr('save') : context.tr('removeMedia'));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saved = !next);
      toastError(context, e);
    }
  }

  void _copyLink() {
    Clipboard.setData(ClipboardData(text: 'https://fadfada.app/p/${widget.post.id}'));
    toast(context, context.tr('linkCopied'));
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: context.tr('delete'),
      message: context.tr('deleteConfirm'),
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await PostRepo.delete(widget.post.id);
      if (!mounted) return;
      widget.onDeleted?.call();
      widget.onChanged?.call();
      toast(context, context.tr('done'));
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  Future<void> _openMenu() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_canDelete)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                title: Text(ctx.tr('delete'),
                    style: const TextStyle(color: AppColors.danger, fontSize: 13.5)),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ListTile(
              leading: const Icon(Icons.link_rounded),
              title: Text(ctx.tr('copyLink'), style: const TextStyle(fontSize: 13.5)),
              onTap: () => Navigator.pop(ctx, 'copy'),
            ),
            ListTile(
              leading: const Icon(Icons.flag_rounded, color: AppColors.muted),
              title: Text(ctx.tr('report'), style: const TextStyle(fontSize: 13.5)),
              onTap: () => Navigator.pop(ctx, 'report'),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'delete':
        await _delete();
        break;
      case 'copy':
        _copyLink();
        break;
      case 'report':
        await showReportSheet(context, targetType: 'post', targetId: widget.post.id);
        break;
    }
  }

  void _openProfile() {
    final id = widget.post.authorId;
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfilePage(userId: id)),
    );
  }

  void _openDetails() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PostDetailPage(postId: widget.post.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final ar = context.isAr;
    final name = post.isAnonymous || post.authorDisplayName == null
        ? context.tr('anonName')
        : post.authorDisplayName!;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppAvatar(
                url: post.isAnonymous ? null : post.authorAvatarUrl,
                name: name,
                anonymous: post.isAnonymous,
                size: 42,
                onTap: post.isAnonymous ? null : _openProfile,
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
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13.8, fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (!post.isAnonymous) ...[
                          const SizedBox(width: 5),
                          const Icon(Icons.verified_rounded,
                              size: 13, color: AppColors.blue),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      post.isAnonymous
                          ? '${context.tr('anonymous')} · ${timeAgo(post.createdAt, ar: ar)}'
                          : '@${post.authorUsername ?? ''} · ${timeAgo(post.createdAt, ar: ar)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.3, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _openMenu,
                icon: const Icon(Icons.more_horiz_rounded, size: 20),
                splashRadius: 20,
              ),
            ],
          ),
          if (post.content.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _openDetails,
              child: Text(
                post.content,
                maxLines: widget.compact ? 6 : 20,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, height: 1.65),
              ),
            ),
          ],
          if (post.hasMedia) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _openDetails,
              child: MediaBlock(
                url: post.mediaUrl!,
                isVideo: post.isVideo,
                aspectRatio: 4 / 3.4,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              _Action(
                icon: _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: _liked ? AppColors.pink : AppColors.muted,
                label: compactNumber(_likes),
                onTap: _toggleLike,
              ),
              _Action(
                icon: Icons.mode_comment_outlined,
                label: compactNumber(_comments),
                onTap: _openDetails,
              ),
              _Action(
                icon: _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                color: _saved ? AppColors.violet : AppColors.muted,
                onTap: _toggleSave,
              ),
              const Spacer(),
              _Action(
                icon: Icons.share_outlined,
                onTap: _copyLink,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String? label;
  final Color? color;
  final VoidCallback onTap;

  const _Action({required this.icon, this.label, this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.muted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 19, color: c),
            if (label != null && label != '0') ...[
              const SizedBox(width: 5),
              Text(label!, style: TextStyle(fontSize: 11.8, color: c)),
            ],
          ],
        ),
      ),
    );
  }
}
