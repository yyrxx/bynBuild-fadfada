import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import 'db.dart';
import 'models.dart';

/// Maps low-level failures to a stable code the UI can localise.
String errorCode(Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'auth_invalid';
    if (m.contains('already registered') || m.contains('already been registered')) return 'email_in_use';
    if (m.contains('password') && m.contains('6')) return 'weak_password';
    if (m.contains('email not confirmed')) return 'email_unconfirmed';
    if (m.contains('rate limit')) return 'rate_limited';
    return 'unknown';
  }
  if (e is PostgrestException) {
    if (e.code == '42501') return 'no_permission';
    if (e.code == '23505') return 'duplicate';
    if (e.code == '23502') return 'unknown';
    if (e.message.toLowerCase().contains('blocked')) return 'blocked_action';
    return 'unknown';
  }
  if (e is StorageException) {
    final m = e.message.toLowerCase();
    if (m.contains('exceeded')) return 'too_large';
    if (m.contains('mime')) return 'bad_type';
    return 'upload_failed';
  }
  if (e is SocketException) return 'network';
  return 'unknown';
}

String localizeError(String code, String Function(String key) tr) {
  const map = {
    'auth_invalid': 'invalidCredentials',
    'email_in_use': 'emailInUse',
    'weak_password': 'weakPassword',
    'email_unconfirmed': 'emailUnconfirmed',
    'rate_limited': 'rateLimited',
    'no_permission': 'noPermission',
    'duplicate': 'duplicateEntry',
    'blocked_action': 'blockedAction',
    'too_large': 'fileTooLarge',
    'bad_type': 'badFileType',
    'upload_failed': 'uploadFailed',
    'network': 'networkError',
    'unknown': 'errorOccurred',
  };
  return tr(map[code] ?? 'errorOccurred');
}

String describeError(Object e, String Function(String key) tr) =>
    localizeError(errorCode(e), tr);

// ---------------------------------------------------------------------------
class AuthRepo {
  static Future<AuthResponse> signIn(String email, String password) =>
      sb.auth.signInWithPassword(email: email.trim(), password: password);

  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) =>
      sb.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'username': username, 'display_name': displayName},
      );

  static Future<void> signOut() => sb.auth.signOut();

  static Future<void> resetPassword(String email) =>
      sb.auth.resetPasswordForEmail(email.trim());

  static Future<void> changePassword(String password) =>
      sb.auth.updateUser(UserAttributes(password: password));

  static Future<bool> isUsernameFree(String username) async {
    final rows = await sb
        .from('profiles')
        .select('id')
        .ilike('username', username.trim())
        .limit(1);
    return asRows(rows).isEmpty;
  }
}

// ---------------------------------------------------------------------------
class ProfileRepo {
  static Future<Profile?> byId(String id) async {
    final row = await sb.from('profiles').select().eq('id', id).maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }

  static Future<Profile?> byUsername(String username) async {
    final row = await sb
        .from('profiles')
        .select()
        .ilike('username', username.trim())
        .maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }

  static Future<Map<String, Profile>> byIds(List<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await sb.from('profiles').select().inFilter('id', ids);
    final out = <String, Profile>{};
    for (final r in asRows(rows)) {
      final p = Profile.fromMap(r);
      out[p.id] = p;
    }
    return out;
  }

  static Future<List<Profile>> search(String q, {int limit = 24, int offset = 0}) async {
    final rows = await sb
        .from('profiles')
        .select()
        .or('username.ilike.%${q.trim()}%,display_name.ilike.%${q.trim()}%')
        .order('followers_count', ascending: false)
        .range(offset, offset + limit - 1);
    return asRows(rows).map(Profile.fromMap).toList();
  }

  static Future<List<Profile>> suggestions({int limit = 10}) async {
    final me = currentUserId;
    final following = await SocialRepo.followingIds();
    final exclude = <String>[...following, if (me != null) me];
    dynamic q = sb.from('profiles').select();
    if (exclude.isNotEmpty) {
      q = q.not('id', 'in', '(${exclude.map((e) => '"$e"').join(',')})');
    }
    final rows = await q.order('followers_count', ascending: false).limit(limit);
    return asRows(rows).map(Profile.fromMap).toList();
  }

  static Future<void> update(Map<String, dynamic> patch) {
    return sb.from('profiles').update(patch).eq('id', currentUserId!);
  }

  static Future<List<String>> followerIds(String userId) async {
    final rows = await sb.from('follows').select('follower_id').eq('following_id', userId);
    return asRows(rows).map((r) => asString(r['follower_id'])).toList();
  }

  static Future<List<String>> followingIdsOf(String userId) async {
    final rows = await sb.from('follows').select('following_id').eq('follower_id', userId);
    return asRows(rows).map((r) => asString(r['following_id'])).toList();
  }
}

// ---------------------------------------------------------------------------
class SocialRepo {
  static Future<bool> isFollowing(String userId) async {
    final rows = await sb
        .from('follows')
        .select('follower_id')
        .eq('follower_id', currentUserId!)
        .eq('following_id', userId)
        .limit(1);
    return asRows(rows).isNotEmpty;
  }

  static Future<List<String>> followingIds() async {
    final me = currentUserId;
    if (me == null) return [];
    final rows = await sb.from('follows').select('following_id').eq('follower_id', me);
    return asRows(rows).map((r) => asString(r['following_id'])).toList();
  }

  static Future<void> follow(String userId) =>
      sb.from('follows').insert({'follower_id': currentUserId, 'following_id': userId});

  static Future<void> unfollow(String userId) => sb
      .from('follows')
      .delete()
      .eq('follower_id', currentUserId!)
      .eq('following_id', userId);

  static Future<bool> isPostLiked(String postId) async {
    final rows = await sb
        .from('post_likes')
        .select('post_id')
        .eq('user_id', currentUserId!)
        .eq('post_id', postId)
        .limit(1);
    return asRows(rows).isNotEmpty;
  }

  static Future<Set<String>> likedPostIds(List<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await sb
        .from('post_likes')
        .select('post_id')
        .eq('user_id', currentUserId!)
        .inFilter('post_id', ids);
    return asRows(rows).map((r) => asString(r['post_id'])).toSet();
  }

  static Future<Set<String>> savedPostIds(List<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await sb
        .from('saves')
        .select('post_id')
        .eq('user_id', currentUserId!)
        .inFilter('post_id', ids);
    return asRows(rows).map((r) => asString(r['post_id'])).toSet();
  }

  static Future<void> likePost(String postId, bool like) async {
    if (like) {
      await sb.from('post_likes').upsert({
        'post_id': postId,
        'user_id': currentUserId,
      });
    } else {
      await sb
          .from('post_likes')
          .delete()
          .eq('post_id', postId)
          .eq('user_id', currentUserId!);
    }
  }

  static Future<void> savePost(String postId, bool save) async {
    if (save) {
      await sb.from('saves').upsert({'post_id': postId, 'user_id': currentUserId});
    } else {
      await sb.from('saves').delete().eq('post_id', postId).eq('user_id', currentUserId!);
    }
  }

  static Future<List<String>> blockedIds() async {
    final rows = await sb.from('blocks').select('blocked_id').eq('blocker_id', currentUserId!);
    return asRows(rows).map((r) => asString(r['blocked_id'])).toList();
  }

  static Future<bool> isBlocked(String userId) async {
    final ids = await blockedIds();
    return ids.contains(userId);
  }

  static Future<void> block(String userId) =>
      sb.from('blocks').insert({'blocker_id': currentUserId, 'blocked_id': userId});

  static Future<void> unblock(String userId) => sb
      .from('blocks')
      .delete()
      .eq('blocker_id', currentUserId!)
      .eq('blocked_id', userId);

  static Future<void> report({
    required String targetType,
    required String targetId,
    required String reason,
    String details = '',
  }) =>
      sb.from('reports').insert({
        'reporter_id': currentUserId,
        'target_type': targetType,
        'target_id': targetId,
        'reason': reason,
        'details': details,
      });

  static Future<List<Post>> savedPosts({int limit = 40}) async {
    final rows = await sb
        .from('saves')
        .select('post_id, created_at')
        .eq('user_id', currentUserId!)
        .order('created_at', ascending: false)
        .limit(limit);
    final ids = asRows(rows).map((r) => asString(r['post_id'])).toList();
    if (ids.isEmpty) return [];
    final posts = await sb.from('posts_feed').select().inFilter('id', ids);
    final list = asRows(posts).map(Post.fromMap).toList();
    list.sort((a, b) => ids.indexOf(a.id).compareTo(ids.indexOf(b.id)));
    return list;
  }
}

// ---------------------------------------------------------------------------
class PostRepo {
  static Future<List<Post>> feed({
    int offset = 0,
    int limit = 12,
    String? groupId,
    String? authorId,
    String? mediaType,
    bool followingOnly = false,
  }) async {
    dynamic q = sb.from('posts_feed').select();
    if (groupId != null) q = q.eq('group_id', groupId);
    if (authorId != null) q = q.eq('author_id', authorId);
    if (mediaType != null) q = q.eq('media_type', mediaType);
    if (followingOnly) {
      final ids = await SocialRepo.followingIds();
      final me = currentUserId;
      if (me != null) ids.add(me);
      if (ids.isEmpty) return [];
      q = q.inFilter('author_id', ids);
    }
    final rows = await q.order('created_at', ascending: false).range(offset, offset + limit - 1);
    return asRows(rows).map(Post.fromMap).toList();
  }

  static Future<List<Post>> trending({int limit = 20}) async {
    final rows = await sb
        .from('posts_feed')
        .select()
        .order('like_count', ascending: false)
        .limit(limit);
    return asRows(rows).map(Post.fromMap).toList();
  }

  static Future<List<Post>> search(String q, {int limit = 20, int offset = 0}) async {
    final rows = await sb
        .from('posts_feed')
        .select()
        .ilike('content', '%${q.trim()}%')
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);
    return asRows(rows).map(Post.fromMap).toList();
  }

  static Future<List<Post>> myAnonymousPosts({int limit = 30}) async {
    final rows = await sb
        .from('posts')
        .select()
        .eq('author_id', currentUserId!)
        .eq('is_anonymous', true)
        .order('created_at', ascending: false)
        .limit(limit);
    return asRows(rows).map(Post.fromMap).toList();
  }

  static Future<Post?> byId(String id) async {
    final row = await sb.from('posts_feed').select().eq('id', id).maybeSingle();
    return row == null ? null : Post.fromMap(row);
  }

  static Future<String> create({
    required String content,
    String? mediaUrl,
    String? mediaType,
    bool anonymous = false,
    String? groupId,
  }) async {
    final row = await sb
        .from('posts')
        .insert({
          'author_id': currentUserId,
          'content': content.trim(),
          'media_url': mediaUrl,
          'media_type': mediaType,
          'is_anonymous': anonymous,
          'group_id': groupId,
        })
        .select('id')
        .single();
    return asString(asMap(row)['id']);
  }

  static Future<void> delete(String postId) =>
      sb.from('posts').delete().eq('id', postId);
}

// ---------------------------------------------------------------------------
class CommentRepo {
  static Future<List<Comment>> list(String postId, {int limit = 200}) async {
    final rows = await sb
        .from('comments_feed')
        .select()
        .eq('post_id', postId)
        .order('created_at', ascending: true)
        .limit(limit);
    return asRows(rows).map(Comment.fromMap).toList();
  }

  static Future<void> add({
    required String postId,
    required String content,
    bool anonymous = false,
    String? parentId,
  }) =>
      sb.from('comments').insert({
        'post_id': postId,
        'author_id': currentUserId,
        'parent_id': parentId,
        'content': content.trim(),
        'is_anonymous': anonymous,
      });

  static Future<void> delete(String id) => sb.from('comments').delete().eq('id', id);

  static Future<Set<String>> likedIds(List<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await sb
        .from('comment_likes')
        .select('comment_id')
        .eq('user_id', currentUserId!)
        .inFilter('comment_id', ids);
    return asRows(rows).map((r) => asString(r['comment_id'])).toSet();
  }

  static Future<void> like(String commentId, bool like) async {
    if (like) {
      await sb.from('comment_likes').upsert({
        'comment_id': commentId,
        'user_id': currentUserId,
      });
    } else {
      await sb
          .from('comment_likes')
          .delete()
          .eq('comment_id', commentId)
          .eq('user_id', currentUserId!);
    }
  }
}

// ---------------------------------------------------------------------------
class StoryRepo {
  static Future<List<Story>> active() async {
    final rows = await sb
        .from('stories_active')
        .select()
        .order('created_at', ascending: true);
    return asRows(rows).map(Story.fromMap).toList();
  }

  static Future<List<Story>> mine() async {
    final me = currentUserId;
    if (me == null) return [];
    final rows = await sb
        .from('stories')
        .select()
        .eq('author_id', me)
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('created_at', ascending: false);
    return asRows(rows).map(Story.fromMap).toList();
  }

  static Future<void> create({
    required String mediaUrl,
    required String mediaType,
    String caption = '',
  }) =>
      sb.from('stories').insert({
        'author_id': currentUserId,
        'media_url': mediaUrl,
        'media_type': mediaType,
        'caption': caption.trim(),
      });

  static Future<void> delete(String id) => sb.from('stories').delete().eq('id', id);

  static Future<void> markViewed(String id) =>
      sb.rpc('mark_story_viewed', params: {'p_story': id});
}

// ---------------------------------------------------------------------------
class GroupRepo {
  static Future<List<GroupModel>> mine() async {
    final me = currentUserId;
    if (me == null) return [];
    final rows = await sb.from('group_members').select('group_id, role').eq('user_id', me);
    final roles = <String, String>{};
    for (final r in asRows(rows)) {
      roles[asString(r['group_id'])] = asString(r['role']);
    }
    if (roles.isEmpty) return [];
    final groups = await sb.from('groups').select().inFilter('id', roles.keys.toList());
    return asRows(groups)
        .map((g) => GroupModel.fromMap(g, myRole: roles[asString(g['id'])]))
        .toList();
  }

  static Future<List<GroupModel>> discover({String q = '', int limit = 30, int offset = 0}) async {
    dynamic query = sb.from('groups').select();
    if (q.trim().isNotEmpty) {
      query = query.or('name.ilike.%${q.trim()}%,description.ilike.%${q.trim()}%');
    }
    final rows = await query.order('member_count', ascending: false).range(offset, offset + limit - 1);
    return asRows(rows).map((g) => GroupModel.fromMap(g)).toList();
  }

  static Future<GroupModel?> byId(String id) async {
    final row = await sb.from('groups').select().eq('id', id).maybeSingle();
    if (row == null) return null;
    final me = currentUserId;
    String? role;
    String? pending;
    if (me != null) {
      final m = await sb
          .from('group_members')
          .select('role')
          .eq('group_id', id)
          .eq('user_id', me)
          .maybeSingle();
      if (m != null) role = asString(asMap(m)['role']);
      if (role == null) {
        final req = await sb
            .from('group_join_requests')
            .select('status')
            .eq('group_id', id)
            .eq('user_id', me)
            .maybeSingle();
        if (req != null) pending = asString(asMap(req)['status']);
      }
    }
    return GroupModel.fromMap(row, myRole: role, pendingStatus: pending);
  }

  static Future<List<GroupMember>> members(String groupId) async {
    final rows = await sb
        .from('group_members')
        .select('user_id, role, joined_at')
        .eq('group_id', groupId)
        .order('joined_at', ascending: true);
    final list = asRows(rows);
    final profiles = await ProfileRepo.byIds(list.map((r) => asString(r['user_id'])).toList());
    return list.map((r) {
      final id = asString(r['user_id']);
      final p = profiles[id];
      return GroupMember(
        userId: id,
        role: asString(r['role']),
        username: p?.username ?? '',
        displayName: p?.displayName ?? '',
        avatarUrl: p?.avatarUrl,
        joinedAt: asDate(r['joined_at']),
      );
    }).toList();
  }

  static Future<List<JoinRequest>> requests(String groupId) async {
    final rows = await sb
        .from('group_join_requests')
        .select('id, user_id, status, created_at')
        .eq('group_id', groupId)
        .eq('status', 'pending')
        .order('created_at', ascending: true);
    final list = asRows(rows);
    final profiles = await ProfileRepo.byIds(list.map((r) => asString(r['user_id'])).toList());
    return list.map((r) {
      final id = asString(r['user_id']);
      final p = profiles[id];
      return JoinRequest(
        id: asString(r['id']),
        userId: id,
        username: p?.username ?? '',
        displayName: p?.displayName ?? '',
        avatarUrl: p?.avatarUrl,
        status: asString(r['status']),
        createdAt: asDate(r['created_at']),
      );
    }).toList();
  }

  static Future<String> join(String groupId) async {
    final res = await sb.rpc('join_group', params: {'p_group': groupId});
    return asString(res);
  }

  static Future<void> respond(String requestId, bool accept) =>
      sb.rpc('respond_join_request', params: {'p_request': requestId, 'p_accept': accept});

  static Future<void> leave(String groupId) =>
      sb.rpc('leave_group', params: {'p_group': groupId});

  static Future<void> removeMember(String groupId, String userId) =>
      sb.rpc('remove_group_member', params: {'p_group': groupId, 'p_user': userId});

  static Future<void> promote(String groupId, String userId) =>
      sb.rpc('promote_member', params: {'p_group': groupId, 'p_user': userId});

  static Future<String> create({
    required String name,
    String description = '',
    bool isPrivate = false,
    String? avatarUrl,
  }) async {
    final res = await sb.rpc('create_group', params: {
      'p_name': name,
      'p_description': description,
      'p_is_private': isPrivate,
      'p_avatar': avatarUrl,
    });
    return asString(res);
  }

  static Future<void> delete(String groupId) =>
      sb.rpc('delete_group', params: {'p_group': groupId});
}

// ---------------------------------------------------------------------------
class NotificationRepo {
  static Future<List<AppNotification>> list({int limit = 40, int offset = 0}) async {
    final rows = await sb
        .from('notifications')
        .select('id, type, actor_id, post_id, comment_id, group_id, is_read, created_at')
        .eq('user_id', currentUserId!)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);
    final list = asRows(rows);
    final actors = await ProfileRepo.byIds(
      list.map((r) => asString(r['actor_id'])).where((e) => e.isNotEmpty).toList(),
    );
    return list.map((r) {
      final actorId = asStringOrNull(r['actor_id']);
      final p = actorId == null ? null : actors[actorId];
      return AppNotification(
        id: asString(r['id']),
        type: asString(r['type']),
        actorId: actorId,
        actorUsername: p?.username,
        actorDisplayName: p?.displayName,
        actorAvatarUrl: p?.avatarUrl,
        postId: asStringOrNull(r['post_id']),
        groupId: asStringOrNull(r['group_id']),
        isRead: asBool(r['is_read']),
        createdAt: asDate(r['created_at']),
      );
    }).toList();
  }

  static Future<int> unreadCount() async {
    final rows = await sb
        .from('notifications')
        .select('id')
        .eq('user_id', currentUserId!)
        .eq('is_read', false)
        .limit(99);
    return asRows(rows).length;
  }

  static Future<void> markAllRead() async {
    await sb
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', currentUserId!)
        .eq('is_read', false);
  }

  static Future<void> markRead(String id) =>
      sb.from('notifications').update({'is_read': true}).eq('id', id);

  static Future<void> remove(String id) =>
      sb.from('notifications').delete().eq('id', id);
}

// ---------------------------------------------------------------------------
class AdminRepo {
  static Future<AdminStats> stats() async {
    final res = await sb.rpc('admin_stats');
    return AdminStats.fromMap(res);
  }

  static Future<List<Profile>> users({String q = '', int limit = 40, int offset = 0}) async {
    dynamic query = sb.from('profiles').select();
    if (q.trim().isNotEmpty) {
      query = query.or('username.ilike.%${q.trim()}%,display_name.ilike.%${q.trim()}%');
    }
    final rows = await query.order('created_at', ascending: false).range(offset, offset + limit - 1);
    return asRows(rows).map(Profile.fromMap).toList();
  }

  static Future<void> setBan(String userId, bool banned, {String? reason}) =>
      sb.rpc('admin_ban_user', params: {
        'p_user': userId,
        'p_banned': banned,
        'p_reason': reason,
      });

  static Future<void> setRole(String userId, String role) =>
      sb.rpc('admin_set_role', params: {'p_user': userId, 'p_role': role});

  static Future<void> hidePost(String postId, bool hidden) =>
      sb.rpc('admin_hide_post', params: {'p_post': postId, 'p_hidden': hidden});

  static Future<void> deletePost(String postId) =>
      sb.rpc('admin_delete_post', params: {'p_post': postId});

  static Future<void> deleteComment(String commentId) =>
      sb.rpc('admin_delete_comment', params: {'p_comment': commentId});

  static Future<void> deleteGroup(String groupId) =>
      sb.rpc('admin_delete_group', params: {'p_group': groupId});

  static Future<List<Post>> allPosts({int limit = 40, int offset = 0, bool onlyHidden = false}) async {
    dynamic q = sb.from('posts').select(
        'id, content, media_url, media_type, is_anonymous, like_count, comment_count, save_count, group_id, created_at, author_id, is_hidden');
    if (onlyHidden) q = q.eq('is_hidden', true);
    final rows = await q.order('created_at', ascending: false).range(offset, offset + limit - 1);
    return asRows(rows).map(Post.fromMap).toList();
  }

  static Future<List<ReportItem>> reports({String status = 'open', int limit = 40}) async {
    final rows = await sb
        .from('reports')
        .select('id, reporter_id, target_type, target_id, reason, details, status, created_at')
        .eq('status', status)
        .order('created_at', ascending: false)
        .limit(limit);
    final list = asRows(rows);
    final profiles = await ProfileRepo.byIds(list.map((r) => asString(r['reporter_id'])).toList());
    return list.map((r) {
      final item = ReportItem.fromMap(r);
      return ReportItem(
        id: item.id,
        reporterId: item.reporterId,
        targetType: item.targetType,
        targetId: item.targetId,
        reason: item.reason,
        details: item.details,
        status: item.status,
        createdAt: item.createdAt,
        reporterUsername: profiles[item.reporterId]?.username,
      );
    }).toList();
  }

  static Future<void> resolveReport(String id, String status) =>
      sb.rpc('admin_resolve_report', params: {'p_report': id, 'p_status': status});
}

// ---------------------------------------------------------------------------
class StorageRepo {
  static Future<String> uploadFile(XFile file, String kind) async {
    final me = currentUserId;
    if (me == null) throw Exception('not authenticated');
    final name = file.name.isEmpty ? 'file' : file.name;
    final dot = name.lastIndexOf('.');
    final ext = dot >= 0 ? name.substring(dot).toLowerCase() : '';
    final path = '$kind/$me/${DateTime.now().microsecondsSinceEpoch}$ext';
    final bytes = await file.readAsBytes();
    await sb.storage.from(AppConfig.mediaBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: file.mimeType ?? _mime(ext), upsert: false),
        );
    return sb.storage.from(AppConfig.mediaBucket).getPublicUrl(path);
  }

  static String _mime(String ext) {
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.gif':
        return 'image/gif';
      case '.mp4':
        return 'video/mp4';
      case '.mov':
        return 'video/quicktime';
      case '.webm':
        return 'video/webm';
      default:
        return 'image/jpeg';
    }
  }
}

/// Convenience used across the app to keep error dialogs consistent.
Future<void> guard(Future<void> Function() action, void Function(Object) onError) async {
  try {
    await action();
  } catch (e) {
    onError(e);
  }
}
