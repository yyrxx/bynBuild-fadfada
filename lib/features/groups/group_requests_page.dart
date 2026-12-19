import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

class GroupRequestsPage extends StatefulWidget {
  const GroupRequestsPage({super.key, required this.groupId});

  final String groupId;

  @override
  State<GroupRequestsPage> createState() => _GroupRequestsPageState();
}

class _GroupRequestsPageState extends State<GroupRequestsPage> {
  List<JoinRequest> _requests = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await GroupRepo.requests(widget.groupId);
      if (!mounted) return;
      setState(() {
        _requests = list;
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

  Future<void> _respond(JoinRequest r, bool accept) async {
    try {
      await GroupRepo.respond(r.id, accept);
      await _load();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('joinRequests'))),
      child: _loading
          ? const LoadingState()
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : _requests.isEmpty
                  ? EmptyState(
                      icon: Icons.person_add_alt_1_rounded,
                      title: context.tr('empty'),
                    )
                  : RefreshIndicator(
                      color: AppColors.violet,
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
                        itemCount: _requests.length,
                        itemBuilder: (context, i) {
                          final r = _requests[i];
                          return GlassCard(
                            margin: const EdgeInsets.only(bottom: 10),
                            radius: 18,
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    AppAvatar(
                                      url: r.avatarUrl,
                                      name: r.displayName,
                                      size: 40,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            r.displayName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 13.2,
                                                fontWeight: FontWeight.w700),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '@${r.username} · ${timeAgo(r.createdAt, ar: context.isAr)}',
                                            style: const TextStyle(
                                                fontSize: 10.8,
                                                color: AppColors.muted),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: PrimaryButton(
                                        label: context.tr('accept'),
                                        height: 40,
                                        onPressed: () => _respond(r, true),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: GhostButton(
                                        label: context.tr('reject'),
                                        color: AppColors.danger,
                                        onPressed: () => _respond(r, false),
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
