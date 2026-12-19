import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../groups/group_detail_page.dart';
import '../post/post_detail_page.dart';
import '../profile/profile_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  static final ValueNotifier<int> refreshSignal = ValueNotifier<int>(0);

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage>
    with AutomaticKeepAliveClientMixin {
  final PagedListController _controller = PagedListController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    NotificationsPage.refreshSignal.addListener(_reload);
  }

  @override
  void dispose() {
    NotificationsPage.refreshSignal.removeListener(_reload);
    super.dispose();
  }

  void _reload() => _controller.reload();

  String _text(BuildContext context, AppNotification n) {
    switch (n.type) {
      case 'like':
        return context.tr('notifLike');
      case 'comment':
        return context.tr('notifComment');
      case 'reply':
        return context.tr('notifReply');
      case 'comment_like':
        return context.tr('notifCommentLike');
      case 'follow':
        return context.tr('notifFollow');
      case 'group_request':
        return context.tr('notifGroupRequest');
      case 'group_accepted':
        return context.tr('notifGroupAccepted');
      case 'group_rejected':
        return context.tr('notifGroupRejected');
      default:
        return context.tr('notifications');
    }
  }

  IconData _icon(String type) {
    switch (type) {
      case 'like':
      case 'comment_like':
        return Icons.favorite_rounded;
      case 'comment':
      case 'reply':
        return Icons.mode_comment_rounded;
      case 'follow':
        return Icons.person_add_alt_1_rounded;
      default:
        return Icons.groups_rounded;
    }
  }

  Future<void> _open(AppNotification n) async {
    try {
      if (!n.isRead) await NotificationRepo.markRead(n.id);
    } catch (_) {}
    if (!mounted) return;
    _reload();
    if (n.postId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PostDetailPage(postId: n.postId!)),
      );
    } else if (n.groupId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => GroupDetailPage(groupId: n.groupId!)),
      );
    } else if (n.actorId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProfilePage(userId: n.actorId)),
      );
    }
  }

  Future<void> _markAll() async {
    try {
      await NotificationRepo.markAllRead();
      _reload();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 10, 4),
          child: Row(
            children: [
              Text(
                context.tr('notifications'),
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              TextButton(
                onPressed: _markAll,
                child: Text(
                  context.tr('markAllRead'),
                  style: const TextStyle(fontSize: 11.5, color: AppColors.violet),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: PagedList<AppNotification>(
            controller: _controller,
            pageSize: 20,
            emptyIcon: Icons.notifications_none_rounded,
            emptyTitle: context.tr('noNotifications'),
            loader: (offset, limit) =>
                NotificationRepo.list(offset: offset, limit: limit),
            itemBuilder: (context, n) => GlassCard(
              margin: const EdgeInsets.only(bottom: 8),
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              onTap: () => _open(n),
              tint: n.isRead ? null : AppColors.violet.withOpacity(0.10),
              child: Row(
                children: [
                  Stack(
                    children: [
                      AppAvatar(
                        url: n.actorAvatarUrl,
                        name: n.actorDisplayName,
                        size: 40,
                      ),
                      Positioned(
                        bottom: -2,
                        right: -2,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            gradient: AppColors.brand,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.bg, width: 1.6),
                          ),
                          child: Icon(_icon(n.type), size: 10, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${n.actorDisplayName ?? context.tr('anonName')} ${_text(context, n)}',
                          style: const TextStyle(fontSize: 12.6, height: 1.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          timeAgo(n.createdAt, ar: context.isAr),
                          style: const TextStyle(
                              fontSize: 10.5, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  if (!n.isRead)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.violet,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
