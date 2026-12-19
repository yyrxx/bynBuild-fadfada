import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart';
import '../explore/explore_page.dart';
import '../feed/home_page.dart';
import '../groups/groups_page.dart';
import '../notifications/notifications_page.dart';
import '../post/create_post_page.dart';
import '../profile/profile_page.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;
  int _unread = 0;

  static const List<Widget> _pages = [
    HomePage(),
    ExplorePage(),
    GroupsPage(),
    NotificationsPage(),
    ProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    _refreshUnread();
  }

  Future<void> _refreshUnread() async {
    try {
      final count = await NotificationRepo.unreadCount();
      if (mounted) setState(() => _unread = count);
    } catch (_) {}
  }

  void _select(int i) {
    setState(() => _index = i);
    if (i == 3) _refreshUnread();
  }

  Future<void> _createPost() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreatePostPage()),
    );
    if (created == true) {
      HomePage.refreshSignal.value++;
      NotificationsPage.refreshSignal.value++;
      setState(() => _index = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = <_NavItem>[
      _NavItem(Icons.home_outlined, Icons.home_rounded, context.tr('home')),
      _NavItem(Icons.explore_outlined, Icons.explore_rounded, context.tr('explore')),
      _NavItem(Icons.groups_outlined, Icons.groups_rounded, context.tr('groups')),
      _NavItem(Icons.notifications_none_rounded, Icons.notifications_rounded,
          context.tr('notifications')),
      _NavItem(Icons.person_outline_rounded, Icons.person_rounded,
          context.tr('profile')),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const AppBackdrop(),
          SafeArea(
            bottom: false,
            child: IndexedStack(index: _index, children: _pages),
          ),
        ],
      ),
      floatingActionButton: _index == 0
          ? Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: FloatingActionButton(
                onPressed: _createPost,
                backgroundColor: AppColors.violet,
                elevation: 6,
                child: const Icon(Icons.edit_rounded, color: Colors.white),
              ),
            )
          : null,
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.bg2.withOpacity(0.94)
              : Colors.white.withOpacity(0.96),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.hairline),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.28),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++) _item(context, items[i], i),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, _NavItem item, int i) {
    final active = _index == i;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _select(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      gradient: active ? AppColors.brand : null,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      active ? item.activeIcon : item.icon,
                      size: 21,
                      color: active ? Colors.white : AppColors.muted,
                    ),
                  ),
                  if (i == 3 && _unread > 0)
                    Positioned(
                      top: -3,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppColors.pink,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _unread > 99 ? '99+' : '$_unread',
                          style: const TextStyle(
                              fontSize: 8, color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                  color: active ? AppColors.violet : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem(this.icon, this.activeIcon, this.label);
}
