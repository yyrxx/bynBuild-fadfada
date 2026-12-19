String pad2(int v) => v.toString().padLeft(2, '0');

String timeAgo(DateTime date, {bool ar = true}) {
  final diff = DateTime.now().difference(date);
  if (diff.inSeconds < 45) return ar ? 'الآن' : 'just now';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return ar ? 'قبل $m د' : '${m}m ago';
  }
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return ar ? 'قبل $h س' : '${h}h ago';
  }
  if (diff.inDays < 7) {
    final d = diff.inDays;
    return ar ? 'قبل $d ي' : '${d}d ago';
  }
  return '${date.year}/${pad2(date.month)}/${pad2(date.day)}';
}

String fullDate(DateTime date) =>
    '${date.year}/${pad2(date.month)}/${pad2(date.day)}';

String compactNumber(int value) {
  if (value < 1000) return '$value';
  if (value < 1000000) {
    final v = value / 1000;
    return '${v.toStringAsFixed(v >= 10 ? 0 : 1)}K';
  }
  final v = value / 1000000;
  return '${v.toStringAsFixed(1)}M';
}

String initialsOf(String? name) {
  final n = (name ?? '').trim();
  if (n.isEmpty) return '؟';
  final parts = n.split(RegExp(r'\s+'));
  if (parts.length == 1) return parts.first.characters1();
  return '${parts.first.characters1()}${parts[1].characters1()}';
}

extension _FirstChar on String {
  String characters1() => isEmpty ? '' : substring(0, 1).toUpperCase();
}
