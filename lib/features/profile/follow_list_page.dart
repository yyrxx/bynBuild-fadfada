import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'profile_page.dart';

class FollowListPage extends StatefulWidget {
  const FollowListPage({
    super.key,
    required this.userId,
    required this.showFollowers,
  });

  final String userId;
  final bool showFollowers;

  @override
  State<FollowListPage> createState() => _FollowListPageState();
}

class _FollowListPageState extends State<FollowListPage> {
  List<Profile> _users = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final ids = widget.showFollowers
          ? await ProfileRepo.followerIds(widget.userId)
          : await ProfileRepo.followingIdsOf(widget.userId);
      final map = await ProfileRepo.byIds(ids);
      if (!mounted) return;
      setState(() {
        _users = ids.map((id) => map[id]).whereType<Profile>().toList();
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

  @override
  Widget build(BuildContext context) {
    final title =
        context.tr(widget.showFollowers ? 'followers' : 'following');
    return GradientScaffold(
      appBar: AppBar(title: Text(title)),
      child: _loading
          ? const LoadingState()
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : _users.isEmpty
                  ? EmptyState(icon: Icons.people_outline_rounded, title: context.tr('empty'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
                      itemCount: _users.length,
                      itemBuilder: (context, i) {
                        final u = _users[i];
                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          radius: 18,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProfilePage(userId: u.id),
                            ),
                          ),
                          child: Row(
                            children: [
                              AppAvatar(
                                  url: u.avatarUrl, name: u.displayName, size: 40),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      u.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 13.2,
                                          fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '@${u.username}',
                                      style: const TextStyle(
                                          fontSize: 10.8, color: AppColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded,
                                  size: 18, color: AppColors.muted),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
