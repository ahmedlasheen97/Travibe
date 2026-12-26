import 'package:travibe/features/calls/data/call_models.dart';
import 'chat_resource_parsers.dart';
import 'package:travibe/l10n/l10n.dart';

/// Conversation resources supplied by the backend contract. Message endpoints
/// have their own contract; a last-message snapshot does not enable sending.
class ChatParticipant {
  const ChatParticipant({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.online,
    this.username,
    this.countryCode,
    this.onlineStatus,
    this.lastSeenAt,
    this.isFollowing,
    this.followsYou,
    this.isBlocked,
    this.followersCount,
    this.followingCount,
  });
  final String id, name;
  final String? avatarUrl;
  final bool? online;
  final String? username, countryCode, onlineStatus;
  final DateTime? lastSeenAt;
  final bool? isFollowing, followsYou, isBlocked;
  final int? followersCount, followingCount;

  factory ChatParticipant.fromJson(Map<String, dynamic> json) =>
      ChatParticipant(
        id: json['id'] == null ? '' : chatId(json['id']),
        name: chatString(json['name']) ?? L10n.current.unavailableUser,
        username: chatString(json['username']),
        countryCode: chatString(json['country_code']),
        avatarUrl: chatString(json['avatar_url']),
        // The schema describes a string but does not specify its enum values.
        // Keep it opaque; do not infer online/offline from non-empty strings.
        onlineStatus: json['is_online'] is String
            ? json['is_online'] as String
            : null,
        lastSeenAt: chatDate(json['last_seen_at']),
        isFollowing: chatBool(json['is_following']),
        followsYou: chatBool(json['follows_you']),
        isBlocked: chatBool(json['is_blocked']),
        followersCount: chatCount(json['followers_count']),
        followingCount: chatCount(json['following_count']),
      );
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.participant,
    this.preview = '',
    this.updatedAt,
    this.unread = 0,
    this.hasUnreadCount = true,
    this.canSend = false,
    this.lastMessage,
    this.lastMessageAt,
    this.isMuted,
    this.isBlocked,
    this.acceptedAt,
    this.isAccepted,
    this.lastReadMessageId,
    this.createdAt,
    this.canCall = false,
  });
  final String id;
  final ChatParticipant participant;
  final String preview;
  final DateTime? updatedAt;
  final int unread;
  final bool hasUnreadCount;

  /// Must be supplied by a verified permission/request-state adapter.
  final bool canSend;
  final ChatLastMessage? lastMessage;
  final DateTime? lastMessageAt, acceptedAt, createdAt;
  final bool? isMuted, isBlocked, isAccepted;
  final String? lastReadMessageId;

  /// `can_call`: the server allows a voice call here.
  final bool canCall;

  ChatConversation withSending(bool allowed) => ChatConversation(
    id: id,
    participant: participant,
    preview: preview,
    updatedAt: updatedAt,
    unread: unread,
    hasUnreadCount: hasUnreadCount,
    canSend: allowed,
    lastMessage: lastMessage,
    lastMessageAt: lastMessageAt,
    isMuted: isMuted,
    isBlocked: isBlocked,
    acceptedAt: acceptedAt,
    isAccepted: isAccepted,
    lastReadMessageId: lastReadMessageId,
    createdAt: createdAt,
    canCall: canCall,
  );

  ChatConversation withUnread(int value) => ChatConversation(
    id: id,
    participant: participant,
    preview: preview,
    updatedAt: updatedAt,
    unread: value,
    hasUnreadCount: hasUnreadCount,
    canSend: canSend,
    lastMessage: lastMessage,
    lastMessageAt: lastMessageAt,
    isMuted: isMuted,
    isBlocked: isBlocked,
    acceptedAt: acceptedAt,
    isAccepted: isAccepted,
    lastReadMessageId: lastReadMessageId,
    createdAt: createdAt,
    canCall: canCall,
  );

  /// The same thread and place in the list, showing [last] (an edit of the
  /// latest message).
  ChatConversation withLastMessage(ChatLastMessage last) => ChatConversation(
    id: id,
    participant: participant,
    preview: _previewOf(last, participant),
    updatedAt: updatedAt,
    unread: unread,
    hasUnreadCount: hasUnreadCount,
    canSend: canSend,
    lastMessage: last,
    lastMessageAt: lastMessageAt,
    isMuted: isMuted,
    isBlocked: isBlocked,
    acceptedAt: acceptedAt,
    isAccepted: isAccepted,
    lastReadMessageId: lastReadMessageId,
    createdAt: createdAt,
    canCall: canCall,
  );

  static String _previewOf(
    ChatLastMessage? last,
    ChatParticipant participant,
  ) => last?.isDeleted == true
      ? ''
      : last?.storyExpiresAt != null
      ? storyReplyLabel(
          incoming:
              participant.id.isNotEmpty && last!.senderId == participant.id,
          available: true,
        )
      : last?.type == 'post'
      ? L10n.current.sharedAPost
      : last?.type == 'call'
      ? last!.call?.title(outgoing: last.senderId != participant.id) ??
            L10n.current.audioCall
      : last?.body ??
            switch (last?.type) {
              'image' => L10n.current.photoLabel,
              'voice' => L10n.current.voiceMessage,
              'video' => L10n.current.videoLabel,
              _ => '',
            };

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    final other = chatObject(json['other_user']);
    final snapshot = chatObject(json['last_message']);
    final last = snapshot == null ? null : ChatLastMessage.fromJson(snapshot);
    final participant = other == null
        ? ChatParticipant(id: '', name: L10n.current.unavailableUser)
        : ChatParticipant.fromJson(other);
    return ChatConversation(
      id: chatId(json['id']),
      participant: participant,
      lastMessage: last,
      preview: _previewOf(last, participant),
      unread: chatCount(json['unread_count']) ?? 0,
      hasUnreadCount:
          json['unread_count'] is int && (json['unread_count'] as int) >= 0,
      lastMessageAt: chatDate(json['last_message_at']),
      updatedAt: chatDate(json['updated_at']),
      createdAt: chatDate(json['created_at']),
      isMuted: chatBool(json['is_muted']),
      isBlocked: chatBool(json['is_blocked']),
      acceptedAt: chatDate(json['accepted_at']),
      isAccepted: chatBool(json['is_accepted']),
      lastReadMessageId: json['last_read_message_id'] == null
          ? null
          : chatId(json['last_read_message_id']),
      canCall: chatBool(json['can_call']) == true,
      canSend:
          chatBool(json['is_accepted']) == true &&
          chatBool(json['is_blocked']) == false,
    );
  }
}

/// Preserve nested media/poster/reply structures without guessing their schema,
/// URL keys, message enum values or per-recipient receipt semantics.
class ChatLastMessage {
  ChatLastMessage.fromJson(Map<String, dynamic> json)
    : id = json['id'] == null ? null : chatId(json['id']),
      conversationId = json['conversation_id'] == null
          ? null
          : chatId(json['conversation_id']),
      senderId = json['sender_id'] == null ? null : chatId(json['sender_id']),
      type = chatString(json['type']),
      body = chatString(json['body']),
      media = freezeChatJson(json['media']),
      poster = freezeChatJson(json['poster']),
      replyTo = freezeChatJson(json['reply_to']),
      durationMs = chatCount(json['duration_ms']),
      postId = json['post_id'] == null ? null : chatId(json['post_id']),
      sharedPost = ChatSharedPost.tryParse(json['post']),
      story = ChatSharedStory.tryParse(json['story']),
      storyExpiresAt = chatDate(json['story_expires_at']),
      call = CallSummary.tryParse(json['call']),
      isDeleted = chatBool(json['is_deleted']),
      deliveredAt = chatDate(json['delivered_at']),
      readAt = chatDate(json['read_at']),
      createdAt = chatDate(json['created_at']),
      updatedAt = chatDate(json['updated_at']),
      deletedAt = chatDate(json['deleted_at']);

  /// The same snapshot with the quoted message's edited text.
  ChatLastMessage.edited(ChatLastMessage source, this.body)
    : id = source.id,
      conversationId = source.conversationId,
      senderId = source.senderId,
      type = source.type,
      media = source.media,
      poster = source.poster,
      replyTo = source.replyTo,
      durationMs = source.durationMs,
      postId = source.postId,
      sharedPost = source.sharedPost,
      story = source.story,
      storyExpiresAt = source.storyExpiresAt,
      call = source.call,
      isDeleted = source.isDeleted,
      deliveredAt = source.deliveredAt,
      readAt = source.readAt,
      createdAt = source.createdAt,
      updatedAt = source.updatedAt,
      deletedAt = source.deletedAt;
  final String? id, conversationId, senderId, type, body;
  final Object? media, poster, replyTo;
  final int? durationMs;

  /// Shared post ID for `post` messages; kept when [sharedPost] is null.
  final String? postId;
  final ChatSharedPost? sharedPost;

  /// Story card of a story reply; null once the viewer can't open it.
  final ChatSharedStory? story;

  /// Non-null marks a story reply; kept after the story is gone.
  final DateTime? storyExpiresAt;

  /// Finished voice call of a `call` message.
  final CallSummary? call;
  final bool? isDeleted;
  final DateTime? deliveredAt, readAt, createdAt, updatedAt, deletedAt;
}

/// Compact post card embedded in `post` messages (`SharedPostResource`).
/// Null on a message when the post was removed or the viewer may no longer
/// open it; the message keeps its `post_id`.
class ChatSharedPost {
  const ChatSharedPost({
    required this.id,
    required this.author,
    this.content,
    this.imageUrl,
    this.url,
    this.createdAt,
  });
  final String id;
  final ChatParticipant author;
  final String? content;
  final Uri? imageUrl, url;
  final DateTime? createdAt;

  /// Returns null for a missing card; throws for a malformed one.
  static ChatSharedPost? tryParse(Object? value) {
    final json = chatObject(value);
    if (json == null) return null;
    final user = chatObject(json['user']);
    final media = json['media'];
    final first = media is List && media.isNotEmpty
        ? chatObject(media.first)
        : null;
    return ChatSharedPost(
      id: chatId(json['id']),
      author: user == null
          ? ChatParticipant(id: '', name: L10n.current.travibeMember)
          : ChatParticipant.fromJson(user),
      content: chatString(json['content']),
      // A video's own link is a file or a playlist, never an image.
      imageUrl:
          chatHttpsUri(first?['thumbnail_url']) ??
          (first?['type'] == 'video' ? null : chatHttpsUri(first?['url'])),
      url: chatHttpsUri(json['url']),
      createdAt: chatDate(json['created_at']),
    );
  }
}

/// Compact story card on a story reply (`SharedStoryResource`). Null on a
/// message when the viewer may no longer open the story.
class ChatSharedStory {
  const ChatSharedStory({
    required this.id,
    required this.userId,
    this.thumbnailUrl,
    this.expiresAt,
    this.isReshare = false,
  });
  final String id, userId;
  final Uri? thumbnailUrl;
  final DateTime? expiresAt;
  final bool isReshare;

  /// Returns null for a missing card; throws for a malformed one.
  static ChatSharedStory? tryParse(Object? value) {
    final json = chatObject(value);
    if (json == null) return null;
    return ChatSharedStory(
      id: chatId(json['id']),
      userId: chatId(json['user_id']),
      thumbnailUrl: chatHttpsUri(json['thumbnail_url']),
      expiresAt: chatDate(json['expires_at']),
      isReshare: chatBool(json['is_reshare']) == true,
    );
  }
}

/// Label shown on a story reply. [incoming] is true for the story owner (the
/// message came from the other person).
String storyReplyLabel({required bool incoming, required bool available}) =>
    !available
    ? L10n.current.storyUnavailable
    : incoming
    ? L10n.current.repliedStory
    : L10n.current.repliedTheirStory;

enum ChatMessageKind { text, image, audio, video, post, call, unsupported }

/// The backend rejects edits later than this after `created_at`.
const chatEditWindow = Duration(hours: 2);

enum ChatDelivery { sending, sent, delivered, seen, failed }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.kind,
    this.text = '',
    this.createdAt,
    this.mediaUrl,
    this.thumbnailUrl,
    this.mediaId,
    this.mediaWidth,
    this.mediaHeight,
    this.duration,
    this.delivery = ChatDelivery.sent,
    this.conversationId,
    this.updatedAt,
    this.editedAt,
    this.deletedAt,
    this.deliveredAt,
    this.readAt,
    this.isDeleted = false,
    this.replyTo,
    this.postId,
    this.sharedPost,
    this.story,
    this.storyExpiresAt,
    this.call,
  });
  final String id, senderId, text;
  final ChatMessageKind kind;
  final DateTime? createdAt;
  final Uri? mediaUrl, thumbnailUrl;
  final String? mediaId;
  final int? mediaWidth, mediaHeight;
  final Duration? duration;
  final ChatDelivery delivery;
  final String? conversationId;
  final DateTime? updatedAt, deletedAt, deliveredAt, readAt;

  /// When the sender last edited the message; null when never edited.
  final DateTime? editedAt;
  final bool isDeleted;
  final ChatLastMessage? replyTo;

  /// Shared post ID for [ChatMessageKind.post]; kept when [sharedPost] is
  /// null so the bubble can show "Post unavailable".
  final String? postId;
  final ChatSharedPost? sharedPost;

  /// Story card of a story reply; null once the viewer can't open the story.
  final ChatSharedStory? story;

  /// Non-null marks a story reply; kept after the story is gone.
  final DateTime? storyExpiresAt;

  /// Finished voice call of a [ChatMessageKind.call]; its sender called.
  final CallSummary? call;

  bool get isStoryReply => storyExpiresAt != null;

  /// The story can still be shown: the card is present and not expired.
  /// Expiry doesn't touch the message, so this is checked against [now].
  bool storyAvailable(DateTime now) =>
      story != null && storyExpiresAt != null && now.isBefore(storyExpiresAt!);

  /// Null keeps the current value.
  ChatMessage copyWith({
    String? text,
    ChatLastMessage? replyTo,
    DateTime? editedAt,
    DateTime? deliveredAt,
    DateTime? readAt,
    ChatDelivery? delivery,
  }) => ChatMessage(
    id: id,
    senderId: senderId,
    kind: kind,
    text: text ?? this.text,
    createdAt: createdAt,
    mediaUrl: mediaUrl,
    thumbnailUrl: thumbnailUrl,
    mediaId: mediaId,
    mediaWidth: mediaWidth,
    mediaHeight: mediaHeight,
    duration: duration,
    delivery: delivery ?? this.delivery,
    conversationId: conversationId,
    updatedAt: updatedAt,
    editedAt: editedAt ?? this.editedAt,
    deletedAt: deletedAt,
    deliveredAt: deliveredAt ?? this.deliveredAt,
    readAt: readAt ?? this.readAt,
    isDeleted: isDeleted,
    replyTo: replyTo ?? this.replyTo,
    postId: postId,
    sharedPost: sharedPost,
    story: story,
    storyExpiresAt: storyExpiresAt,
    call: call,
  );

  ChatMessage asDeleted() => ChatMessage(
    id: id,
    senderId: senderId,
    kind: kind,
    conversationId: conversationId,
    createdAt: createdAt,
    isDeleted: true,
    delivery: delivery,
  );

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    if (json['is_deleted'] == null || json['type'] is! String) {
      throw const FormatException('Invalid message resource.');
    }
    final deleted = chatBool(json['is_deleted']) == true;
    final read = chatDate(json['read_at']),
        delivered = chatDate(json['delivered_at']);
    final media = json['media'];
    if (!deleted && media is! List) {
      throw const FormatException('Invalid message media.');
    }
    Uri? url;
    if (!deleted && media is List && media.isNotEmpty) {
      final resource = chatObject(media.first);
      final raw = chatString(resource?['url']);
      final candidate = raw == null ? null : Uri.tryParse(raw);
      if (candidate != null &&
          candidate.scheme == 'https' &&
          candidate.host.isNotEmpty &&
          candidate.userInfo.isEmpty) {
        url = candidate;
      }
    }
    Uri? preview(Object? value) {
      final raw = value is String ? Uri.tryParse(value) : null;
      return raw != null &&
              raw.scheme == 'https' &&
              raw.host.isNotEmpty &&
              raw.userInfo.isEmpty
          ? raw
          : null;
    }

    final thumbnail = !deleted && media is List && media.isNotEmpty
        ? preview(chatObject(media.first)?['thumbnail_url'])
        : null;
    final firstMedia = !deleted && media is List && media.isNotEmpty
        ? chatObject(media.first)
        : null;
    int? dimension(String key) {
      final value = firstMedia?[key];
      return value is int && value > 0 ? value : null;
    }

    final poster = chatObject(json['poster']);
    final reply = chatObject(json['reply_to']);
    return ChatMessage(
      id: chatId(json['id']),
      senderId: chatId(json['sender_id']),
      conversationId: chatId(json['conversation_id']),
      kind: switch (json['type']) {
        'text' => ChatMessageKind.text,
        'image' => ChatMessageKind.image,
        'voice' => ChatMessageKind.audio,
        'video' => ChatMessageKind.video,
        'post' => ChatMessageKind.post,
        'call' => ChatMessageKind.call,
        _ => ChatMessageKind.unsupported,
      },
      postId: deleted || json['post_id'] == null
          ? null
          : chatId(json['post_id']),
      sharedPost: deleted ? null : ChatSharedPost.tryParse(json['post']),
      story: deleted ? null : ChatSharedStory.tryParse(json['story']),
      storyExpiresAt: deleted ? null : chatDate(json['story_expires_at']),
      call: deleted ? null : CallSummary.tryParse(json['call']),
      text: deleted ? '' : chatString(json['body']) ?? '',
      createdAt: chatDate(json['created_at']),
      updatedAt: chatDate(json['updated_at']),
      editedAt: deleted ? null : chatDate(json['edited_at']),
      deletedAt: chatDate(json['deleted_at']),
      isDeleted: deleted,
      mediaUrl: url,
      mediaWidth: dimension('width'),
      mediaHeight: dimension('height'),
      thumbnailUrl:
          thumbnail ??
          preview(poster?['thumbnail_url']) ??
          preview(poster?['url']),
      mediaId:
          !deleted &&
              media is List &&
              media.isNotEmpty &&
              chatObject(media.first)?['id'] != null
          ? chatId(chatObject(media.first)!['id'])
          : null,
      duration: chatCount(json['duration_ms']) == null
          ? null
          : Duration(milliseconds: chatCount(json['duration_ms'])!),
      replyTo: reply == null || reply.isEmpty
          ? null
          : ChatLastMessage.fromJson(reply),
      readAt: read,
      deliveredAt: delivered,
      delivery: read != null
          ? ChatDelivery.seen
          : delivered != null
          ? ChatDelivery.delivered
          : ChatDelivery.sent,
    );
  }
}

/// Continuation is opaque: the adapter determines cursor vs page semantics.
class ChatPage<T> {
  ChatPage(Iterable<T> items, {this.continuation, this.total})
    : items = List.unmodifiable(items);
  final List<T> items;
  final String? continuation;
  final int? total;
}

class ChatCapabilities {
  const ChatCapabilities({
    this.list = false,
    this.messages = false,
    this.create = false,
    this.sendText = false,
    this.requests = false,
    this.requestActions = false,
    this.read = false,
    this.remove = false,
    this.detail = false,
    this.attachments = false,
  });
  final bool list,
      messages,
      create,
      sendText,
      requests,
      requestActions,
      read,
      remove,
      detail,
      attachments;
}

/// Authoritative receipts are monotonic. A late REST snapshot must not downgrade
/// a read event, resurrect a tombstone, or overwrite a newer server revision.
ChatMessage reconcileChatMessage(ChatMessage existing, ChatMessage incoming) {
  if (existing.id != incoming.id) return incoming;
  final oldTime = existing.updatedAt, newTime = incoming.updatedAt;
  final oldEdit = existing.editedAt, newEdit = incoming.editedAt;
  // Timestamps have second precision: on a tie the later edit wins.
  final newerEdit =
      oldTime != null &&
      newTime != null &&
      oldTime.isAtSameMomentAs(newTime) &&
      oldEdit != null &&
      (newEdit == null || oldEdit.isAfter(newEdit));
  final selected =
      existing.isDeleted && !incoming.isDeleted ||
          !incoming.isDeleted &&
              oldTime != null &&
              (newTime == null || oldTime.isAfter(newTime) || newerEdit)
      ? existing
      : incoming;
  DateTime? latest(DateTime? a, DateTime? b) => a == null
      ? b
      : b == null || a.isAfter(b)
      ? a
      : b;
  final read = latest(existing.readAt, incoming.readAt);
  final delivered = latest(
    latest(existing.deliveredAt, incoming.deliveredAt),
    read,
  );
  return selected.copyWith(
    deliveredAt: delivered,
    readAt: read,
    delivery: read != null
        ? ChatDelivery.seen
        : delivered != null
        ? ChatDelivery.delivered
        : null,
  );
}
