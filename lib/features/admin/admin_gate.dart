import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'admin_reports_page.dart';
import 'admin_users_page.dart';

class AdminGatePage extends StatelessWidget {
  const AdminGatePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (!auth.isAdmin) {
      return GradientScaffold(
        appBar: AppBar(title: Text(context.tr('adminPanel'))),
        child: EmptyState(
          icon: Icons.lock_rounded,
          title: context.tr('noAccess'),
        ),
      );
    }
    return const AdminDashboardPage();
  }
}

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  AdminStats? _stats;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final stats = await AdminRepo.stats();
      if (!mounted) return;
      setState(() {
        _stats = stats;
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
    return GradientScaffold(
      appBar: AppBar(
        title: Text(context.tr('adminPanel')),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded, size: 20)),
        ],
      ),
      child: _loading
          ? const LoadingState()
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : RefreshIndicator(
                  color: AppColors.violet,
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 30),
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.75,
                        children: [
                          _statCard(context.tr('totalUsers'),
                              '${_stats!.users}', Icons.people_alt_rounded),
                          _statCard(context.tr('totalPosts'),
                              '${_stats!.posts}', Icons.article_rounded),
                          _statCard(context.tr('totalGroups'),
                              '${_stats!.groups}', Icons.groups_rounded),
                          _statCard(context.tr('totalReports'),
                              '${_stats!.openReports}', Icons.flag_rounded,
                              accent: _stats!.openReports > 0),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _nav(context, context.tr('manageUsers'), Icons.people_alt_outlined,
                          () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const AdminUsersPage()))),
                      _nav(context, context.tr('managePosts'), Icons.article_outlined,
                          () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const AdminPostsPage()))),
                      _nav(context, context.tr('manageGroups'), Icons.groups_outlined,
                          () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const AdminGroupsPage()))),
                      _nav(context, context.tr('manageReports'), Icons.flag_outlined,
                          () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const AdminReportsPage()))),
                      const SizedBox(height: 14),
                      Text(
                        '${context.tr('banned')}: ${_stats!.banned} · '
                        '${context.tr('comments')}: ${_stats!.comments} · '
                        '${context.tr('stories')}: ${_stats!.stories}',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, {bool accent = false}) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 20, color: accent ? AppColors.danger : AppColors.violet),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _nav(BuildContext context, String label, IconData icon, VoidCallback onTap) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      onTap: onTap,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, size: 20),
        title: Text(label, style: const TextStyle(fontSize: 13.5)),
        trailing:
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.muted),
      ),
    );
  }
}
