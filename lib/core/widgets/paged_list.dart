import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import 'common.dart';

/// Small helper so pages can trigger a reload of a paged list from outside.
class PagedListController {
  Future<void> Function()? _reload;
  Future<void> reload() async => _reload?.call();
}

/// Infinite-scroll list with pull-to-refresh, loading / empty / error states.
class PagedList<T> extends StatefulWidget {
  final Future<List<T>> Function(int offset, int limit) loader;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget? header;
  final Widget? topSliver;
  final String emptyTitle;
  final String? emptySubtitle;
  final IconData emptyIcon;
  final EdgeInsetsGeometry padding;
  final int pageSize;
  final PagedListController? controller;
  final ScrollPhysics? physics;
  final Color? refreshColor;

  const PagedList({
    super.key,
    required this.loader,
    required this.itemBuilder,
    required this.emptyTitle,
    this.emptySubtitle,
    this.emptyIcon = Icons.auto_awesome_rounded,
    this.header,
    this.topSliver,
    this.padding = const EdgeInsets.fromLTRB(14, 8, 14, 120),
    this.pageSize = 12,
    this.controller,
    this.physics,
    this.refreshColor,
  });

  @override
  State<PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<PagedList<T>> {
  final ScrollController _scroll = ScrollController();
  final List<T> _items = [];
  bool _initialLoading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    widget.controller?._reload = _reload;
    _scroll.addListener(_onScroll);
    _fetch(reset: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 320) {
      if (!_loadingMore && _hasMore && !_initialLoading) _fetch();
    }
  }

  Future<void> _reload() => _fetch(reset: true);

  Future<void> _fetch({bool reset = false}) async {
    if (reset) {
      if (mounted) setState(() => _initialLoading = _items.isEmpty);
      _hasMore = true;
    } else {
      if (_loadingMore) return;
      if (mounted) setState(() => _loadingMore = true);
    }

    try {
      final batch = await widget.loader(reset ? 0 : _items.length, widget.pageSize);
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(batch);
        _hasMore = batch.length >= widget.pageSize;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    } finally {
      if (mounted) {
        setState(() {
          _initialLoading = false;
          _loadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initialLoading) return const LoadingState();

    if (_error != null && _items.isEmpty) {
      return RefreshIndicator(
        color: widget.refreshColor ?? AppColors.violet,
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.18),
            ErrorStateView(error: _error!, onRetry: _reload),
          ],
        ),
      );
    }

    if (_items.isEmpty) {
      return RefreshIndicator(
        color: widget.refreshColor ?? AppColors.violet,
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (widget.header != null) widget.header!,
            SizedBox(height: MediaQuery.of(context).size.height * 0.10),
            EmptyState(
              icon: widget.emptyIcon,
              title: widget.emptyTitle,
              subtitle: widget.emptySubtitle,
            ),
          ],
        ),
      );
    }

    final headerCount = widget.header == null ? 0 : 1;
    final loadingFooter = _loadingMore ? 1 : 0;

    return RefreshIndicator(
      color: widget.refreshColor ?? AppColors.violet,
      onRefresh: _reload,
      child: ListView.builder(
        controller: _scroll,
        physics: widget.physics ?? const AlwaysScrollableScrollPhysics(),
        padding: widget.padding,
        itemCount: headerCount + _items.length + loadingFooter,
        itemBuilder: (context, index) {
          if (headerCount == 1 && index == 0) return widget.header!;
          final i = index - headerCount;
          if (i >= _items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          return widget.itemBuilder(context, _items[i]);
        },
      ),
    );
  }
}

/// Simple horizontally scrolling chip row used on explore screens.
class CategoryChips extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  const CategoryChips({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final active = i == selected;
          return GestureDetector(
            onTap: () => onSelect(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: active ? AppColors.brand : null,
                color: active ? null : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? Colors.transparent : AppColors.hairline,
                ),
              ),
              child: Text(
                labels[i],
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : AppColors.muted,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              gradient: AppColors.brand,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

String tr(BuildContext c, String key) => c.tr(key);
