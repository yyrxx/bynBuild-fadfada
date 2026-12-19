import 'repositories.dart';

/// One bulk fetch per page keeps the feed from firing 2 queries per card.
class InteractionCache {
  static final Set<String> liked = <String>{};
  static final Set<String> saved = <String>{};
  static final Set<String> _known = <String>{};
  static final Set<String> likedComments = <String>{};

  static Future<void> prime(Iterable<String> postIds) async {
    final missing = postIds.where((id) => !_known.contains(id)).toList();
    if (missing.isEmpty) return;
    _known.addAll(missing);
    try {
      liked.addAll(await SocialRepo.likedPostIds(missing));
      saved.addAll(await SocialRepo.savedPostIds(missing));
    } catch (_) {
      // non fatal: cards simply render as not-liked
    }
  }

  static Future<void> primeComments(Iterable<String> ids) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    try {
      likedComments.addAll(await CommentRepo.likedIds(list));
    } catch (_) {}
  }

  static void reset() {
    liked.clear();
    saved.clear();
    _known.clear();
    likedComments.clear();
  }
}
