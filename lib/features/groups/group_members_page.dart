import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../profile/profile_page.dart';

class GroupMembersPage extends StatefulWidget {
  const GroupMembersPage({
    super.key,
    required this.groupId,
    this.canManage = false,
  });

  final String groupId;
  final bool canManage;

  @override
  State<GroupMembersPage> createState() => _GroupMembersPageState();
}

class _GroupMembersPageState extends State<GroupMembersPage> {
  List<GroupMember> _members = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final members = await GroupRepo.members(widget.groupId);
      if (!mounted) return;
      setState(() {
        _members = members;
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

  Future<void> _action(GroupMember m, String action) async {
    try {
      if (action == 'promote') {
        await GroupRepo.promote(widget.groupId, m.userId);
      } else if (action == 'remove') {
        final ok = await confirmDialog(
          context,
          title: context.tr('removeMember'),
          destructive: true,
        );
        if (!ok) return;
        await GroupRepo.removeMember(widget.groupId, m.userId);
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'owner':
        return context.tr('owner');
      case 'admin':
        return context.tr('adminRole');
      default:
        return context.tr('member');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('members'))),
      child: _loading
          ? const LoadingState()
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : _members.isEmpty
                  ? EmptyState(
                      icon: Icons.people_outline_rounded,
                      title: context.tr('noMembers'),
                    )
                  : RefreshIndicator(
                      color: AppColors.violet,
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
                        itemCount: _members.length,
                        itemBuilder: (context, i) {
                          final m = _members[i];
                          return GlassCard(
                            margin: const EdgeInsets.only(bottom: 8),
                            radius: 18,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ProfilePage(userId: m.userId),
                              ),
                            ),
                            child: Row(
                              children: [
                                AppAvatar(
                                  url: m.avatarUrl,
                                  name: m.displayName,
                                  size: 40,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 13.2,
                                            fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '@${m.username} · ${fullDate(m.joinedAt)}',
                                        style: const TextStyle(
                                            fontSize: 10.8, color: AppColors.muted),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: m.role == 'member'
                                        ? Colors.white.withOpacity(0.06)
                                        : AppColors.violet.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Text(
                                    _roleLabel(m.role),
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: m.role == 'member'
                                          ? AppColors.muted
                                          : AppColors.violet,
                                    ),
                                  ),
                                ),
                                if (widget.canManage && m.role != 'owner')
                                  PopupMenuButton<String>(
                                    color: AppColors.surfaceAlt,
                                    onSelected: (v) => _action(m, v),
                                    itemBuilder: (ctx) => [
                                      if (m.role == 'member')
                                        PopupMenuItem(
                                          value: 'promote',
                                          child: Text(ctx.tr('makeAdmin')),
                                        ),
                                      PopupMenuItem(
                                        value: 'remove',
                                        child: Text(
                                          ctx.tr('removeMember'),
                                          style: const TextStyle(
                                              color: AppColors.danger),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
