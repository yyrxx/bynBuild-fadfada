import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  int _tab = 0;
  final PagedListController _controller = PagedListController();

  String get _status => ['open', 'resolved', 'dismissed'][_tab];

  Future<void> _resolve(ReportItem r, String status) async {
    try {
      await AdminRepo.resolveReport(r.id, status);
      await _controller.reload();
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('manageReports'))),
      child: Column(
        children: [
          SizedBox(
            height: 42,
            child: CategoryChips(
              labels: [
                context.tr('joinRequests'),
                context.tr('resolve'),
                context.tr('dismiss'),
              ],
              selected: _tab,
              onSelect: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: PagedList<ReportItem>(
              key: ValueKey(_status),
              controller: _controller,
              pageSize: 30,
              emptyIcon: Icons.flag_outlined,
              emptyTitle: context.tr('empty'),
              loader: (offset, limit) => AdminRepo.reports(status: _status),
              itemBuilder: (context, r) => GlassCard(
                margin: const EdgeInsets.only(bottom: 8),
                radius: 18,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            r.targetType,
                            style: const TextStyle(
                                fontSize: 9.5, color: AppColors.danger),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          r.reason,
                          style: const TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        Text(
                          timeAgo(r.createdAt, ar: context.isAr),
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.muted),
                        ),
                      ],
                    ),
                    if (r.details.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        r.details,
                        style: const TextStyle(fontSize: 12, height: 1.5),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      'ID: ${r.targetId}',
                      style: const TextStyle(fontSize: 9.5, color: AppColors.muted),
                    ),
                    if (_status == 'open' && _tab == 0) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: PrimaryButton(
                              label: context.tr('resolve'),
                              height: 38,
                              onPressed: () => _resolve(r, 'resolved'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GhostButton(
                              label: context.tr('dismiss'),
                              onPressed: () => _resolve(r, 'dismissed'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
