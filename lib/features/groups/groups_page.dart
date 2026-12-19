import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../explore/explore_page.dart' show GroupTile;
import 'create_group_page.dart';

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key});

  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> with AutomaticKeepAliveClientMixin {
  int _tab = 0;
  bool _loading = true;
  Object? _error;
  List<GroupModel> _mine = [];
  List<GroupModel> _discover = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final mine = await GroupRepo.mine();
      final discover = await GroupRepo.discover(limit: 40);
      if (!mounted) return;
      setState(() {
        _mine = mine;
        _discover = discover;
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

  Future<void> _create() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreateGroupPage()),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 12, 6),
          child: Row(
            children: [
              Text(
                context.tr('groups'),
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              IconButton(
                onPressed: _create,
                icon: const Icon(Icons.add_circle_outline_rounded),
                tooltip: context.tr('createGroup'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              _tabButton(context.tr('groups'), 0),
              const SizedBox(width: 8),
              _tabButton(context.tr('explore'), 1),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _tabButton(String label, int index) {
    final active = _tab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: active ? AppColors.brand : null,
            color: active ? null : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: active ? Colors.transparent : AppColors.hairline),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const LoadingState();
    if (_error != null) return ErrorStateView(error: _error!, onRetry: _load);

    final list = _tab == 0 ? _mine : _discover;
    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.groups_outlined,
        title: _tab == 0 ? context.tr('empty') : context.tr('noResults'),
        actionLabel: context.tr('createGroup'),
        onAction: _create,
      );
    }

    return RefreshIndicator(
      color: AppColors.violet,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 110),
        children: [
          if (_tab == 0) const SizedBox(height: 2),
          for (final g in list) GroupTile(group: g),
        ],
      ),
    );
  }
}
