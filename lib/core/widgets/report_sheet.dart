import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import '../../data/repositories.dart';
import 'common.dart';

const List<Map<String, String>> _reasons = [
  {'id': 'spam', 'ar': 'محتوى مزعج أو دعائي', 'en': 'Spam or ads'},
  {'id': 'harassment', 'ar': 'تحرش أو إساءة', 'en': 'Harassment or abuse'},
  {'id': 'hate', 'ar': 'خطاب كراهية', 'en': 'Hate speech'},
  {'id': 'nudity', 'ar': 'محتوى غير لائق', 'en': 'Inappropriate content'},
  {'id': 'violence', 'ar': 'عنف أو تهديد', 'en': 'Violence or threats'},
  {'id': 'scam', 'ar': 'احتيال أو نصّاب', 'en': 'Scam or fraud'},
  {'id': 'other', 'ar': 'سبب آخر', 'en': 'Something else'},
];

Future<void> showReportSheet(
  BuildContext context, {
  required String targetType,
  required String targetId,
}) async {
  final ar = context.isAr;
  final picked = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Row(
              children: [
                const Icon(Icons.flag_rounded, size: 20, color: AppColors.danger),
                const SizedBox(width: 9),
                Text(
                  ctx.tr('report'),
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          for (final r in _reasons)
            ListTile(
              dense: true,
              title: Text(ar ? r['ar']! : r['en']!,
                  style: const TextStyle(fontSize: 13.5)),
              trailing: const Icon(Icons.chevron_right_rounded, size: 18),
              onTap: () => Navigator.pop(ctx, r['id']),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  try {
    await SocialRepo.report(
      targetType: targetType,
      targetId: targetId,
      reason: picked,
    );
    if (!context.mounted) return;
    toast(context, context.tr('reportSent'));
  } catch (e) {
    if (!context.mounted) return;
    toastError(context, e);
  }
}

/// Block / report menu for a specific account.
Future<void> showUserActions(
  BuildContext context, {
  required String userId,
  required String username,
  required bool isBlocked,
  required Future<void> Function() onChanged,
}) async {
  final action = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
              color: isBlocked ? AppColors.success : AppColors.danger,
              size: 20,
            ),
            title: Text(
              isBlocked ? ctx.tr('unblock') : '${ctx.tr('block')} @$username',
              style: const TextStyle(fontSize: 13.5),
            ),
            onTap: () => Navigator.pop(ctx, isBlocked ? 'unblock' : 'block'),
          ),
          ListTile(
            leading: const Icon(Icons.flag_rounded, size: 20, color: AppColors.muted),
            title: Text(ctx.tr('report'), style: const TextStyle(fontSize: 13.5)),
            onTap: () => Navigator.pop(ctx, 'report'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;

  if (action == 'report') {
    await showReportSheet(context, targetType: 'user', targetId: userId);
    return;
  }
  try {
    if (action == 'block') {
      await SocialRepo.block(userId);
    } else {
      await SocialRepo.unblock(userId);
    }
    await onChanged();
    if (!context.mounted) return;
    toast(
      context,
      action == 'block' ? context.tr('blockConfirm') : context.tr('unblock'),
    );
  } catch (e) {
    if (!context.mounted) return;
    toastError(context, e);
  }
}
