import 'db.dart';

class Profile {
  final String id;
  final String username;
  final String displayName;
  final String bio;
  final String? avatarUrl;
  final String? coverUrl;
  final String role;
  final bool isBanned;
  final String? bannedReason;
  final bool showFollowers;
  final bool showFollowing;
  final bool showGroups;
  final bool anonymousByDefault;
  final String locale;
  final int followersCount;
  final int followingCount;
  final int postsCount;
  final DateTime createdAt;

  const Profile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.bio,
    required this.avatarUrl,
    required this.coverUrl,
    required this.role,
    required this.isBanned,
    required this.bannedReason,
    required this.showFollowers,
    required this.showFollowing,
    required this.showGroups,
    required this.anonymousByDefault,
    required this.locale,
    required this.followersCount,
    required this.followingCount,
    required this.postsCount,
    required this.createdAt,
  });

  bool get isAdmin => role == 'admin' || role == 'moderator';
  bool get isSuperAdmin => role == 'admin';

  factory Profile.fromMap(dynamic raw) {
    final m = asMap(raw);
    return Profile(
      id: asString(m['id']),
      username: asString(m['username']),
      displayName: asString(m['display_name']),
      bio: asString(m['bio']),
      avatarUrl: asStringOrNull(m['avatar_url']),
      coverUrl: asStringOrNull(m['cover_url']),
      role: asString(m['role']).isEmpty ? 'user' : asString(m['role']),
      isBanned: asBool(m['is_banned']),
      bannedReason: asStringOrNull(m['banned_reason']),
      showFollowers: m['show_followers'] == null ? true : asBool(m['show_followers']),
      showFollowing: m['show_following'] == null ? true : asBool(m['show_following']),
      showGroups: m['show_groups'] == null ? true : asBool(m['show_groups']),
      anonymousByDefault: asBool(m['anonymous_by_default']),
      locale: asString(m['locale']).isEmpty ? 'ar' : asString(m['locale']),
      followersCount: asInt(m['followers_count']),
      followingCount: asInt(m['following_count']),
      postsCount: asInt(m['posts_count']),
      createdAt: asDate(m['created_at']),
    );
  }
}

class Post {
  final String id;
  final String? authorId;
  final String? authorUsername;
  final String? authorDisplayName;
  final String? authorAvatarUrl;
  final String content;
  final String? mediaUrl;
  final String? mediaType;
  final bool isAnonymous;
  final int likeCount;
  final int commentCount;
  final int saveCount;
  final String? groupId;
  final DateTime createdAt;

  const Post({
    required this.id,
    required this.authorId,
    required this.authorUsername,
    required this.authorDisplayName,
    required this.authorAvatarUrl,
    required this.content,
    required this.mediaUrl,
    required this.mediaType,
    required this.isAnonymous,
    required this.likeCount,
    required this.commentCount,
    required this.saveCount,
    required this.groupId,
    required this.createdAt,
  });

  bool get isVideo => mediaType == 'video';
  bool get hasMedia => mediaUrl != null && mediaUrl!.isNotEmpty;

  factory Post.fromMap(dynamic raw) {
    final m = asMap(raw);
    return Post(
      id: asString(m['id']),
      authorId: asStringOrNull(m['author_id']),
      authorUsername: asStringOrNull(m['author_username']),
      authorDisplayName: asStringOrNull(m['author_display_name']),
      authorAvatarUrl: asStringOrNull(m['author_avatar_url']),
      content: asString(m['content']),
      mediaUrl: asStringOrNull(m['media_url']),
      mediaType: asStringOrNull(m['media_type']),
      isAnonymous: asBool(m['is_anonymous']),
      likeCount: asInt(m['like_count']),
      commentCount: asInt(m['comment_count']),
      saveCount: asInt(m['save_count']),
      groupId: asStringOrNull(m['group_id']),
      createdAt: asDate(m['created_at']),
    );
  }

  Post copyWith({int? likeCount, int? commentCount, int? saveCount}) => Post(
        id: id,
        authorId: authorId,
        authorUsername: authorUsername,
        authorDisplayName: authorDisplayName,
        authorAvatarUrl: authorAvatarUrl,
        content: content,
        mediaUrl: mediaUrl,
        mediaType: mediaType,
        isAnonymous: isAnonymous,
        likeCount: likeCount ?? this.likeCount,
        commentCount: commentCount ?? this.commentCount,
        saveCount: saveCount ?? this.saveCount,
        groupId: groupId,
        createdAt: createdAt,
      );
}

class Comment {
  final String id;
  final String postId;
  final String? parentId;
  final String? authorId;
  final String? authorUsername;
  final String? authorDisplayName;
  final String? authorAvatarUrl;
  final String content;
  final bool isAnonymous;
  final int likeCount;
  final DateTime createdAt;

  const Comment({
    required this.id,
    required this.postId,
    required this.parentId,
    required this.authorId,
    required this.authorUsername,
    required this.authorDisplayName,
    required this.authorAvatarUrl,
    required this.content,
    required this.isAnonymous,
    required this.likeCount,
    required this.createdAt,
  });

  factory Comment.fromMap(dynamic raw) {
    final m = asMap(raw);
    return Comment(
      id: asString(m['id']),
      postId: asString(m['post_id']),
      parentId: asStringOrNull(m['parent_id']),
      authorId: asStringOrNull(m['author_id']),
      authorUsername: asStringOrNull(m['author_username']),
      authorDisplayName: asStringOrNull(m['author_display_name']),
      authorAvatarUrl: asStringOrNull(m['author_avatar_url']),
      content: asString(m['content']),
      isAnonymous: asBool(m['is_anonymous']),
      likeCount: asInt(m['like_count']),
      createdAt: asDate(m['created_at']),
    );
  }

  Comment copyWith({int? likeCount}) => Comment(
        id: id,
        postId: postId,
        parentId: parentId,
        authorId: authorId,
        authorUsername: authorUsername,
        authorDisplayName: authorDisplayName,
        authorAvatarUrl: authorAvatarUrl,
        content: content,
        isAnonymous: isAnonymous,
        likeCount: likeCount ?? this.likeCount,
        createdAt: createdAt,
      );
}

class Story {
  final String id;
  final String authorId;
  final String mediaUrl;
  final String mediaType;
  final String caption;
  final int viewCount;
  final DateTime expiresAt;
  final DateTime createdAt;
  final String authorUsername;
  final String authorDisplayName;
  final String? authorAvatarUrl;

  const Story({
    required this.id,
    required this.authorId,
    required this.mediaUrl,
    required this.mediaType,
    required this.caption,
    required this.viewCount,
    required this.expiresAt,
    required this.createdAt,
    required this.authorUsername,
    required this.authorDisplayName,
    required this.authorAvatarUrl,
  });

  bool get isVideo => mediaType == 'video';

  factory Story.fromMap(dynamic raw) {
    final m = asMap(raw);
    return Story(
      id: asString(m['id']),
      authorId: asString(m['author_id']),
      mediaUrl: asString(m['media_url']),
      mediaType: asString(m['media_type']).isEmpty ? 'image' : asString(m['media_type']),
      caption: asString(m['caption']),
      viewCount: asInt(m['view_count']),
      expiresAt: asDate(m['expires_at']),
      createdAt: asDate(m['created_at']),
      authorUsername: asString(m['author_username']),
      authorDisplayName: asString(m['author_display_name']),
      authorAvatarUrl: asStringOrNull(m['author_avatar_url']),
    );
  }
}

class GroupModel {
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String? avatarUrl;
  final bool isPrivate;
  final int memberCount;
  final DateTime createdAt;
  final String? myRole;
  final String? pendingStatus;

  const GroupModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.description,
    required this.avatarUrl,
    required this.isPrivate,
    required this.memberCount,
    required this.createdAt,
    this.myRole,
    this.pendingStatus,
  });

  bool get isMember => myRole != null;
  bool get isAdmin => myRole == 'owner' || myRole == 'admin';
  bool get hasPendingRequest => pendingStatus == 'pending';

  factory GroupModel.fromMap(dynamic raw, {String? myRole, String? pendingStatus}) {
    final m = asMap(raw);
    return GroupModel(
      id: asString(m['id']),
      ownerId: asString(m['owner_id']),
      name: asString(m['name']),
      description: asString(m['description']),
      avatarUrl: asStringOrNull(m['avatar_url']),
      isPrivate: asBool(m['is_private']),
      memberCount: asInt(m['member_count']),
      createdAt: asDate(m['created_at']),
      myRole: myRole,
      pendingStatus: pendingStatus,
    );
  }
}

class GroupMember {
  final String userId;
  final String role;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final DateTime joinedAt;

  const GroupMember({
    required this.userId,
    required this.role,
    required this.username,
    required this.displayName,
    required this.avatarUrl,
    required this.joinedAt,
  });

  factory GroupMember.fromMap(dynamic raw) {
    final m = asMap(raw);
    final p = m['profiles'] == null ? <String, dynamic>{} : asMap(m['profiles']);
    return GroupMember(
      userId: asString(m['user_id']),
      role: asString(m['role']),
      username: asString(p['username']),
      displayName: asString(p['display_name']),
      avatarUrl: asStringOrNull(p['avatar_url']),
      joinedAt: asDate(m['joined_at']),
    );
  }
}

class JoinRequest {
  final String id;
  final String userId;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String status;
  final DateTime createdAt;

  const JoinRequest({
    required this.id,
    required this.userId,
    required this.username,
    required this.displayName,
    required this.avatarUrl,
    required this.status,
    required this.createdAt,
  });

  factory JoinRequest.fromMap(dynamic raw) {
    final m = asMap(raw);
    final p = m['profiles'] == null ? <String, dynamic>{} : asMap(m['profiles']);
    return JoinRequest(
      id: asString(m['id']),
      userId: asString(m['user_id']),
      username: asString(p['username']),
      displayName: asString(p['display_name']),
      avatarUrl: asStringOrNull(p['avatar_url']),
      status: asString(m['status']),
      createdAt: asDate(m['created_at']),
    );
  }
}

class AppNotification {
  final String id;
  final String type;
  final String? actorId;
  final String? actorUsername;
  final String? actorDisplayName;
  final String? actorAvatarUrl;
  final String? postId;
  final String? groupId;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.actorId,
    required this.actorUsername,
    required this.actorDisplayName,
    required this.actorAvatarUrl,
    required this.postId,
    required this.groupId,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromMap(dynamic raw) {
    final m = asMap(raw);
    final a = m['actor'] == null ? <String, dynamic>{} : asMap(m['actor']);
    return AppNotification(
      id: asString(m['id']),
      type: asString(m['type']),
      actorId: asStringOrNull(m['actor_id']),
      actorUsername: asStringOrNull(a['username']),
      actorDisplayName: asStringOrNull(a['display_name']),
      actorAvatarUrl: asStringOrNull(a['avatar_url']),
      postId: asStringOrNull(m['post_id']),
      groupId: asStringOrNull(m['group_id']),
      isRead: asBool(m['is_read']),
      createdAt: asDate(m['created_at']),
    );
  }
}

class ReportItem {
  final String id;
  final String reporterId;
  final String targetType;
  final String targetId;
  final String reason;
  final String details;
  final String status;
  final DateTime createdAt;
  final String? reporterUsername;

  const ReportItem({
    required this.id,
    required this.reporterId,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.details,
    required this.status,
    required this.createdAt,
    required this.reporterUsername,
  });

  factory ReportItem.fromMap(dynamic raw) {
    final m = asMap(raw);
    final r = m['reporter'] == null ? <String, dynamic>{} : asMap(m['reporter']);
    return ReportItem(
      id: asString(m['id']),
      reporterId: asString(m['reporter_id']),
      targetType: asString(m['target_type']),
      targetId: asString(m['target_id']),
      reason: asString(m['reason']),
      details: asString(m['details']),
      status: asString(m['status']),
      createdAt: asDate(m['created_at']),
      reporterUsername: asStringOrNull(r['username']),
    );
  }
}

class AdminStats {
  final int users;
  final int banned;
  final int posts;
  final int hiddenPosts;
  final int comments;
  final int groups;
  final int stories;
  final int openReports;
  final int admins;

  const AdminStats({
    required this.users,
    required this.banned,
    required this.posts,
    required this.hiddenPosts,
    required this.comments,
    required this.groups,
    required this.stories,
    required this.openReports,
    required this.admins,
  });

  factory AdminStats.fromMap(dynamic raw) {
    final m = asMap(raw);
    return AdminStats(
      users: asInt(m['users']),
      banned: asInt(m['banned']),
      posts: asInt(m['posts']),
      hiddenPosts: asInt(m['hidden_posts']),
      comments: asInt(m['comments']),
      groups: asInt(m['groups']),
      stories: asInt(m['stories']),
      openReports: asInt(m['open_reports']),
      admins: asInt(m['admins']),
    );
  }
}
