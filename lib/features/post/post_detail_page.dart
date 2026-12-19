import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/report_sheet.dart';
import '../../data/db.dart';
import '../../data/interaction_cache.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../feed/widgets/post_card.dart';
import '../profile/profile_page.dart';

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({super.key, required this.postId});

  final String postId;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();

  Post? _post;
  List<Comment> _comments = [];
  Comment? _replyTo;
  bool _anonymous = false;
  bool _sending = false;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final post = await PostRepo.byId(widget.postId);
      final comments = await CommentRepo.list(widget.postId);
      await InteractionCache.prime([widget.postId]);
      await InteractionCache.primeComments(comments.map((c) => c.id).toList());
      if (!mounted) return;
      setState(() {
        _post = post;
        _comments = comments;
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

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await CommentRepo.add(
        postId: widget.postId,
        content: text,
        anonymous: _anonymous,
        parentId: _replyTo?.id,
      );
      _input.clear();
      if (!mounted) return;
      setState(() => _replyTo = null);
      await _load();
      if (!mounted) return;
      await Future.delayed(const Duration(milliseconds: 120));
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('comments'))),
      child: Column(
        children: [
          Expanded(child: _body()),
          if (_post != null) _composer(),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const LoadingState();
    if (_error != null) return ErrorStateView(error: _error!, onRetry: _load);
    final post = _post;
    if (post == null) {
      return EmptyState(icon: Icons.delete_outline_rounded, title: context.tr('empty'));
    }

    final roots = _comments.where((c) => c.parentId == null).toList();
    final children = <String, List<Comment>>{};
    for (final c in _comments.where((c) => c.parentId != null)) {
      children.putIfAbsent(c.parentId!, () => []).add(c);
    }

    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
      children: [
        PostCard(post: post, canManage: post.authorId == currentUserId),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text(
            '${context.tr('comments')} · ${_comments.length}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ),
        if (roots.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: EmptyState(
              icon: Icons.mode_comment_outlined,
              title: '—',
            ),
          ),
        for (final root in roots) ...[
          _CommentTile(
            comment: root,
            onReply: () {
              setState(() => _replyTo = root);
              _focus.requestFocus();
            },
            onChanged: _load,
          ),
          for (final reply in children[root.id] ?? <Comment>[])
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 34),
              child: _CommentTile(
                comment: reply,
                small: true,
                onReply: () {
                  setState(() => _replyTo = root);
                  _focus.requestFocus();
                },
                onChanged: _load,
              ),
            ),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _composer() {
    return Container(
      padding: EdgeInsets.fromLTRB(12, 8, 12, MediaQuery.of(context).padding.bottom + 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.22),
        border: const Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_replyTo != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 4),
              child: Row(
                children: [
                  Text(
                    '${context.tr('reply')} · ${_replyTo!.isAnonymous ? context.tr('anonName') : (_replyTo!.authorDisplayName ?? '')}',
                    style: const TextStyle(fontSize: 11, color: AppColors.violet),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(() => _replyTo = null),
                    child: const Icon(Icons.close_rounded, size: 14, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _anonymous = !_anonymous),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _anonymous
                        ? AppColors.violet.withOpacity(0.22)
                        : Colors.white.withOpacity(0.05),
                    border: Border.all(
                      color: _anonymous ? AppColors.violet : AppColors.hairline,
                    ),
                  ),
                  child: Icon(
                    Icons.visibility_off_rounded,
                    size: 18,
                    color: _anonymous ? AppColors.violet : AppColors.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _input,
                  focusNode: _focus,
                  maxLines: 4,
                  minLines: 1,
                  textInputAction: TextInputAction.newline,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: context.tr('addComment'),
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 42,
                height: 42,
                child: Material(
                  color: AppColors.violet,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _sending ? null : _send,
                    child: _sending
                        ? const Padding(
                            padding: EdgeInsets.all(11),
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded, size: 18, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatefulWidget {
  const _CommentTile({
    required this.comment,
    required this.onReply,
    required this.onChanged,
    this.small = false,
  });

  final Comment comment;
  final VoidCallback onReply;
  final VoidCallback onChanged;
  final bool small;

  @override
  State<_CommentTile> createState() => _CommentTileState();
}

class _CommentTileState extends State<_CommentTile> {
  late bool _liked = InteractionCache.likedComments.contains(widget.comment.id);
  late int _likes = widget.comment.likeCount;

  bool get _mine =>
      widget.comment.authorId != null && widget.comment.authorId == currentUserId;

  Future<void> _toggleLike() async {
    final next = !_liked;
    setState(() {
      _liked = next;
      _likes = _likes + (next ? 1 : -1);
      if (_likes < 0) _likes = 0;
    });
    try {
      await CommentRepo.like(widget.comment.id, next);
      if (next) {
        InteractionCache.likedComments.add(widget.comment.id);
      } else {
        InteractionCache.likedComments.remove(widget.comment.id);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _liked = !next);
      toastError(context, e);
    }
  }

  Future<void> _menu() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_mine)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                title: Text(ctx.tr('delete'),
                    style: const TextStyle(color: AppColors.danger, fontSize: 13.5)),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ListTile(
              leading: const Icon(Icons.flag_rounded, size: 20),
              title: Text(ctx.tr('report'), style: const TextStyle(fontSize: 13.5)),
              onTap: () => Navigator.pop(ctx, 'report'),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'delete') {
      final ok = await confirmDialog(context,
          title: context.tr('delete'), destructive: true);
      if (!ok || !mounted) return;
      try {
        await CommentRepo.delete(widget.comment.id);
        widget.onChanged();
      } catch (e) {
        if (!mounted) return;
        toastError(context, e);
      }
    } else if (action == 'report') {
      await showReportSheet(context,
          targetType: 'comment', targetId: widget.comment.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.comment;
    final name = c.isAnonymous ? context.tr('anonName') : (c.authorDisplayName ?? '');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
        radius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppAvatar(
                  url: c.isAnonymous ? null : c.authorAvatarUrl,
                  name: name,
                  anonymous: c.isAnonymous,
                  size: widget.small ? 28 : 32,
                  onTap: c.isAnonymous || c.authorId == null
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProfilePage(userId: c.authorId!),
                            ),
                          ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  timeAgo(c.createdAt, ar: context.isAr),
                  style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
                ),
                IconButton(
                  onPressed: _menu,
                  splashRadius: 18,
                  icon: const Icon(Icons.more_horiz_rounded, size: 18),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 4),
              child: Text(
                c.content,
                style: const TextStyle(fontSize: 13.2, height: 1.6),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                InkWell(
                  onTap: _toggleLike,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                    child: Row(
                      children: [
                        Icon(
                          _liked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 15,
                          color: _liked ? AppColors.pink : AppColors.muted,
                        ),
                        if (_likes > 0) ...[
                          const SizedBox(width: 4),
                          Text('$_likes',
                              style: const TextStyle(
                                  fontSize: 10.8, color: AppColors.muted)),
                        ],
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: widget.onReply,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    child: Text(
                      context.tr('reply'),
                      style: const TextStyle(fontSize: 10.8, color: AppColors.muted),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
