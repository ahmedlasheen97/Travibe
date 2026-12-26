import 'notification_model.dart';
import 'notification_targets.dart';
import 'package:travibe/l10n/l10n.dart';

enum NotificationKind {
  comment,
  follow,
  like,
  messageRequest,
  mention,
  reshare,

  /// About my own reel; the actor is the viewer.
  reel,
  unknown,
}

enum NotificationMediaKind { post, story }

/// Built from the API `preview` block or a verified adapter; never guessed.
class NotificationThumbnail {
  const NotificationThumbnail({required this.url, required this.kind});
  final String url;
  final NotificationMediaKind kind;
  bool get supported {
    final uri = Uri.tryParse(url);
    return uri != null &&
        {'https', 'http'}.contains(uri.scheme) &&
        uri.userInfo.isEmpty &&
        uri.host.isNotEmpty;
  }
}

/// Exact App\Enums\NotificationType values; anything else is `unknown`.
class NotificationPresentationResolver {
  const NotificationPresentationResolver({this.verifiedTypes = laravelTypes});
  static const laravelTypes = <String, NotificationKind>{
    'post_liked': NotificationKind.like,
    'story_liked': NotificationKind.like,
    'comment_liked': NotificationKind.like,
    'post_commented': NotificationKind.comment,
    'comment_replied': NotificationKind.comment,
    'user_followed': NotificationKind.follow,
    'follow_requested': NotificationKind.follow,
    'follow_request_accepted': NotificationKind.follow,
    'message_received': NotificationKind.messageRequest,
    'user_mentioned': NotificationKind.mention,
    'story_reshared': NotificationKind.reshare,
    'reel_published': NotificationKind.reel,
    'reel_failed': NotificationKind.reel,
  };

  /// Types whose sentence can end with the comment text.
  static const _excerptTypes = {
    'post_commented',
    'comment_replied',
    'user_mentioned',
  };

  /// Text after the bold actor name; includes the comment excerpt when known.
  String description(InboxNotification item) {
    final l10n = L10n.current;
    // Figma: "X mentioned you in a story." (no excerpt for stories).
    if (item.type == 'user_mentioned' &&
        normalizedTargetKind(item.targetType) == NotificationTargetKind.story) {
      return l10n.notificationStoryMention;
    }
    final excerpt = item.preview?.excerpt?.trim();
    if (_excerptTypes.contains(item.type) &&
        excerpt != null &&
        excerpt.isNotEmpty) {
      return l10n.notificationExcerpt(item.type, excerpt);
    }
    if (item.type == 'message_received' &&
        item.data['is_story_reply'] == true) {
      return l10n.notificationStoryReply;
    }
    if (item.type == 'message_received' && item.isRequest) {
      return l10n.notificationMessageRequest;
    }
    final others = item.othersCount;
    if (others > 0 &&
        item.actor != null &&
        laravelTypes.containsKey(item.type)) {
      return l10n.notificationWithOthers(
        others,
        l10n.notificationTextOthers(item.type),
      );
    }
    return l10n.notificationText(item.type);
  }

  final Map<String, NotificationKind> verifiedTypes;
  NotificationKind kind(InboxNotification item) =>
      verifiedTypes[item.type] ?? NotificationKind.unknown;

  NotificationThumbnail? thumbnail(InboxNotification item) {
    final url = item.preview?.thumbnailUrl;
    if (url == null) return null;
    final story =
        item.type == 'story_liked' ||
        item.type == 'story_reshared' ||
        normalizedTargetKind(item.targetType) == NotificationTargetKind.story;
    final thumbnail = NotificationThumbnail(
      url: url,
      kind: story ? NotificationMediaKind.story : NotificationMediaKind.post,
    );
    return thumbnail.supported ? thumbnail : null;
  }

  String? secondary(InboxNotification item) {
    if (item.type == 'reel_failed') {
      final reason = item.data['error'];
      return reason is String && reason.trim().isNotEmpty
          ? reason.trim()
          : null;
    }
    if (item.type == 'user_followed' && item.mutualFollowers > 0) {
      final n = item.mutualFollowers;
      return L10n.current.mutualFollowers(n);
    }
    // Text-only liked post: show its excerpt under the summary (Figma).
    if (kind(item) == NotificationKind.like && thumbnail(item) == null) {
      final excerpt = item.preview?.excerpt?.trim();
      if (excerpt != null && excerpt.isNotEmpty) return excerpt;
    }
    return null;
  }

  static String? icon(NotificationKind kind) => switch (kind) {
    NotificationKind.comment => 'assets/images/notification/comment.svg',
    NotificationKind.follow => 'assets/images/notification/followedyou.svg',
    NotificationKind.like => 'assets/images/notification/liked.svg',
    NotificationKind.messageRequest =>
      'assets/images/notification/messagerequest.svg',
    NotificationKind.mention => 'assets/images/icons/mention.svg',
    NotificationKind.reshare => 'assets/images/icons/reshare.svg',
    NotificationKind.reel => 'assets/images/icons/reel.svg',
    NotificationKind.unknown => null,
  };
}
