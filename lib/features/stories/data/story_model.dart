import 'package:travibe/features/stories/data/story_editor_draft.dart';
import 'package:travibe/features/stories/data/story_elements.dart';

int storyId(dynamic value) {
  if (value is! int || value < 1) {
    throw const FormatException('Invalid Story ID');
  }
  return value;
}

Map storyObject(dynamic value) {
  if (value is! Map) throw const FormatException('Invalid Story object');
  return value;
}

String? storyString(dynamic value) {
  if (value != null && value is! String) {
    throw const FormatException('Invalid Story string');
  }
  return value as String?;
}

DateTime? storyDate(dynamic value) {
  if (value == null) return null;
  if (value is! String || DateTime.tryParse(value) == null) {
    throw const FormatException('Invalid Story timestamp');
  }
  return DateTime.parse(value);
}

bool _bool(dynamic value) {
  if (value is! bool) throw const FormatException('Invalid Story flag');
  return value;
}

int _count(dynamic value) {
  if (value is! int || value < 0) {
    throw const FormatException('Invalid Story count');
  }
  return value;
}

class StoryAuthor {
  const StoryAuthor({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.username,
  });
  final int id;
  final String name;
  final String? avatarUrl;

  /// The handle, when the payload carries one (`PublicUserResource` does).
  final String? username;
  factory StoryAuthor.fromJson(dynamic json) {
    final map = storyObject(json);
    if (map['name'] is! String) {
      throw const FormatException('Invalid Story author');
    }
    return StoryAuthor(
      id: storyId(map['id']),
      name: map['name'],
      avatarUrl: storyString(map['avatar_url']),
      username: map['username'] is String ? map['username'] as String : null,
    );
  }
}

class StorySummary {
  StorySummary.fromJson(dynamic json) {
    final map = storyObject(json);
    id = storyId(map['id']);
    thumbnailUrl = storyString(map['thumbnail_url']);
    createdAt = storyDate(map['created_at']);
    expiresAt = storyDate(map['expires_at']);
    viewsCount = _count(map['views_count']);
    hasSeen = _bool(map['has_seen']);
  }
  StorySummary.viewed(StorySummary previous, int count)
    : id = previous.id,
      thumbnailUrl = previous.thumbnailUrl,
      createdAt = previous.createdAt,
      expiresAt = previous.expiresAt,
      viewsCount = count,
      hasSeen = true;
  late final int id;
  late final String? thumbnailUrl;
  late final DateTime? createdAt, expiresAt;
  late final int viewsCount;
  late final bool hasSeen;
}

class StoryGroup {
  StoryGroup.fromJson(dynamic json) {
    final map = storyObject(json);
    user = StoryAuthor.fromJson(map['user']);
    hasUnseen = _bool(map['has_unseen']);
    if (map['stories'] is! List) {
      throw const FormatException('Invalid Story list');
    }
    // The API lists a group newest first; the app plays oldest → newest.
    stories = List.unmodifiable(
      (map['stories'] as List).map(StorySummary.fromJson).toList().reversed,
    );
  }
  StoryGroup._(this.user, this.hasUnseen, this.stories);

  /// [user]'s group built from a flat Story list in the API's newest-first
  /// order (`GET /users/{user}/stories`), played oldest → newest.
  factory StoryGroup.ofNewestFirst(
    StoryAuthor user,
    Iterable<StorySummary> newestFirst,
  ) {
    final items = List<StorySummary>.unmodifiable(
      newestFirst.toList().reversed,
    );
    return StoryGroup._(user, items.any((s) => !s.hasSeen), items);
  }
  StoryGroup reconcile(Map<int, int> seen, Set<int> deleted) {
    if (!stories.any((s) => seen.containsKey(s.id) || deleted.contains(s.id))) {
      return this;
    }
    final items = [
      for (final item in stories)
        if (!deleted.contains(item.id))
          seen.containsKey(item.id)
              ? StorySummary.viewed(item, seen[item.id]!)
              : item,
    ];
    return StoryGroup._(
      user,
      items.any((s) => !s.hasSeen),
      List.unmodifiable(items),
    );
  }

  /// Whether a story with a known expiry is still live at [now].
  bool hasActiveStoryAt(DateTime now) =>
      stories.any((s) => s.expiresAt?.isAfter(now) == true);

  /// This group without stories that expired at [now] (same instance when
  /// none did). Stories without an expiry are kept.
  StoryGroup withoutExpired(DateTime now) {
    bool live(StorySummary s) =>
        s.expiresAt == null || s.expiresAt!.isAfter(now);
    if (stories.every(live)) return this;
    final items = stories.where(live).toList();
    return StoryGroup._(
      user,
      items.any((s) => !s.hasSeen),
      List.unmodifiable(items),
    );
  }

  StoryGroup merge(StoryGroup previous) {
    final merged = {for (final story in previous.stories) story.id: story};
    for (final story in stories) {
      merged[story.id] = story;
    }
    // Story ids grow with creation time: keep oldest → newest.
    return StoryGroup._(
      user,
      hasUnseen || previous.hasUnseen,
      List.unmodifiable(merged.values.toList()..sort((a, b) => a.id - b.id)),
    );
  }

  late final StoryAuthor user;
  late final bool hasUnseen;
  late final List<StorySummary> stories;
}

class StoriesPage {
  StoriesPage.fromJson(dynamic json) {
    final map = storyObject(json);
    if (map['data'] is! List) {
      throw const FormatException('Invalid Stories collection');
    }
    groups = List.unmodifiable((map['data'] as List).map(StoryGroup.fromJson));
    final meta = storyObject(map['meta']);
    page = storyId(meta['current_page']);
    lastPage = storyId(meta['last_page']);
    perPage = storyId(meta['per_page']);
    total = _count(meta['total']);
    if (page > lastPage) {
      throw const FormatException('Invalid Stories pagination');
    }
    final links = storyObject(map['links']);
    for (final field in ['first', 'last', 'next', 'prev']) {
      storyString(links[field]);
    }
  }
  late final List<StoryGroup> groups;
  late final int page, lastPage, perPage, total;
  bool get hasMore => page < lastPage;
}

class StoryMedia {
  StoryMedia.fromJson(dynamic json) {
    final map = storyObject(json);
    id = storyId(map['id']);
    url = storyString(map['url']);
    thumbnailUrl = storyString(map['thumbnail_url']);
  }
  late final int id;
  late final String? url, thumbnailUrl;
}

class StoryDetail {
  StoryDetail.fromJson(dynamic json) {
    final map = storyObject(json);
    id = storyId(map['id']);
    userId = storyId(map['user_id']);
    user = StoryAuthor.fromJson(map['user']);
    if (user.id != userId) throw const FormatException('Invalid Story owner');
    if (map['visibility'] != 'public' && map['visibility'] != 'followers') {
      throw const FormatException('Invalid Story visibility');
    }
    visibility = map['visibility'];
    locationName = storyString(map['location_name']);
    if (map['media'] is! List ||
        (map['media'] as List).length != 1 ||
        map['elements'] is! List ||
        (map['elements'] as List).length > 50) {
      throw const FormatException('Invalid Story content');
    }
    media = StoryMedia.fromJson((map['media'] as List).single);
    // Preserve arbitrary server elements. Only our v1 text codec interprets them.
    elements = List.unmodifiable(map['elements'] as List);
    mentions = StoryMention.listFrom(map['mentions']);
    viewsCount = _count(map['views_count']);
    likesCount = _count(map['likes_count']);
    isLiked = _bool(map['is_liked']);
    isMine = _bool(map['is_mine']);
    hasSeen = _bool(map['has_seen']);
    createdAt = storyDate(map['created_at']);
    expiresAt = storyDate(map['expires_at']);
    // Required by the API, but read leniently so a missing flag only hides
    // the reshare UI instead of failing the whole Story.
    allowMentionReshare = map['allow_mention_reshare'] == true;
    canReshare = map['can_reshare'] == true;
    resharedFrom = StoryResharedFrom.tryParse(map['reshared_from']);
  }
  late final int id, userId, viewsCount, likesCount;

  /// The author lets mentioned users reshare this story.
  late final bool allowMentionReshare;

  /// The server says the current viewer may reshare this story now (false
  /// once they have reshared it).
  late final bool canReshare;

  /// Where this story was reshared from, or null when it isn't a reshare.
  late final StoryResharedFrom? resharedFrom;
  late final StoryAuthor user;
  late final StoryMedia media;
  late final String visibility;
  late final String? locationName;
  late final List<dynamic> elements;

  /// Server-resolved mentions; blocked or unknown handles are omitted.
  late final List<StoryMention> mentions;

  /// The user a `@handle` sticker links to, matched case-insensitively.
  int? mentionedUserId(String username) {
    final handle = username.toLowerCase();
    for (final mention in mentions) {
      if (mention.handle == handle) return mention.userId;
    }
    return null;
  }

  /// The view count the owner sees. `POST /stories/{id}/view` also records
  /// the author's own view (docs/BACKEND_REQUESTS.md asks to stop that), so
  /// when the server says this caller has a view row on their own Story
  /// (`is_mine && has_seen`), it is removed from the count. If the backend
  /// stops recording it, `has_seen` is false and nothing is subtracted.
  int get viewsCountExcludingOwner =>
      isMine && hasSeen && viewsCount > 0 ? viewsCount - 1 : viewsCount;
  late final bool isLiked, isMine, hasSeen;
  late final DateTime? createdAt, expiresAt;
}

class StoryMention {
  const StoryMention({required this.handle, required this.userId});
  final String handle;
  final int userId;

  /// Optional field: malformed entries are dropped rather than failing a Story.
  static List<StoryMention> listFrom(dynamic json) {
    if (json is! List) return const [];
    return List.unmodifiable([
      for (final item in json)
        if (item is Map &&
            item['handle'] is String &&
            item['user'] is Map &&
            item['user']['id'] is int &&
            (item['user']['id'] as int) > 0)
          StoryMention(
            handle: (item['handle'] as String).toLowerCase(),
            userId: item['user']['id'] as int,
          ),
    ]);
  }
}

/// `reshared_from`: `{story_id: int|null, user: PublicUserResource|null}`.
class StoryResharedFrom {
  const StoryResharedFrom({this.storyId, this.user});

  /// The source story, or null once it has expired and been purged.
  final int? storyId;

  /// The original author, or null when the API leaves them out.
  final StoryAuthor? user;

  /// Null only when the story isn't a reshare. Malformed parts are dropped
  /// rather than failing the Story.
  static StoryResharedFrom? tryParse(dynamic json) {
    if (json is! Map) return null;
    final id = json['story_id'];
    StoryAuthor? user;
    try {
      if (json['user'] != null) user = StoryAuthor.fromJson(json['user']);
    } on FormatException {
      user = null;
    }
    return StoryResharedFrom(
      storyId: id is int && id > 0 ? id : null,
      user: user,
    );
  }
}

class CreateStoryRequest {
  CreateStoryRequest({
    required this.mediaId,
    required this.draft,
    this.allowMentionReshare = false,
    this.includeMentions = true,
  });
  final int mediaId;
  final StoryEditorDraft draft;

  /// Send the draft's hidden mentions as `mention_user_ids`. False only for
  /// "Post anyway" after the API rejected them (422).
  final bool includeMentions;

  /// Distinct ids of the people picked with the @ tool, in order. Throws when
  /// any is invalid or there are more than [StoryElements.maxMentions].
  static List<int> mentionIds(List<StoryMentionedUser> mentions) {
    final ids = <int>{for (final m in mentions) m.id}.toList();
    if (ids.length > StoryElements.maxMentions || ids.any((id) => id <= 0)) {
      throw const FormatException('Invalid Story mentions');
    }
    return ids;
  }

  /// Sent as `allow_mention_reshare: true` only when set. The caller must
  /// check eligibility (public story, public account): otherwise the API
  /// returns 422, so the key is never sent as true then.
  final bool allowMentionReshare;

  /// Every new story is public; there is no audience choice.
  static const visibility = 'public';
  Map<String, dynamic> toJson() {
    storyId(mediaId);
    final mentionIds = includeMentions
        ? CreateStoryRequest.mentionIds(draft.mentions)
        : const <int>[];
    return {
      'media_ids': [mediaId],
      // A private account's stories already reach its followers only.
      'visibility': visibility,
      'location_name': null,
      'elements': StoryElements.encode(draft.layers),
      if (mentionIds.isNotEmpty) 'mention_user_ids': mentionIds,
      if (allowMentionReshare) 'allow_mention_reshare': true,
    };
  }
}

class StoryViewerUser {
  StoryViewerUser.fromJson(dynamic json) {
    final map = storyObject(json);
    author = StoryAuthor.fromJson(map);
    username = storyString(map['username']);
    countryCode = storyString(map['country_code']);
    viewedAt = storyDate(map['viewed_at']);
    if (viewedAt == null) {
      throw const FormatException('Missing viewer timestamp');
    }
    isFollowing = _bool(map['is_following']);
    followsYou = _bool(map['follows_you']);
    followRequested = map['follow_requested'] == true;
    hasLiked = _bool(map['has_liked']);
  }
  late final StoryAuthor author;
  late final String? username, countryCode;
  late final DateTime? viewedAt;
  late final bool isFollowing, followsYou, followRequested, hasLiked;
}

class StoryViewersPage {
  StoryViewersPage.fromJson(dynamic json) {
    final map = storyObject(json);
    if (map['data'] is! List) throw const FormatException('Invalid viewers');
    users = List.unmodifiable(
      (map['data'] as List).map(StoryViewerUser.fromJson),
    );
    final meta = storyObject(map['meta']);
    page = storyId(meta['current_page']);
    lastPage = storyId(meta['last_page']);
    perPage = storyId(meta['per_page']);
    total = _count(meta['total']);
    if (page > lastPage) {
      throw const FormatException('Invalid pagination');
    }
    final links = storyObject(map['links']);
    for (final key in ['first', 'last', 'next', 'prev']) {
      storyString(links[key]);
    }
  }
  late final List<StoryViewerUser> users;
  late final int page, lastPage, perPage, total;
  bool get hasMore => page < lastPage;
}
