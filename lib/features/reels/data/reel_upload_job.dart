import 'dart:math' as math;

import 'package:travibe/features/reels/data/reel_upload_session.dart';

/// A checked video plus its caption, ready to upload.
class ReelDraft {
  const ReelDraft({
    required this.path,
    required this.filename,
    required this.contentType,
    required this.size,
    this.caption = '',
    this.visibility = 'public',
    this.wifiOnly = false,
  });
  final String path, filename, contentType, caption, visibility;
  final int size;

  /// A large video, unless its author agreed to mobile data.
  final bool wifiOnly;

  ReelDraft withCaption(String caption) => copyWith(caption: caption);

  ReelDraft copyWith({
    String? path,
    String? caption,
    String? visibility,
    bool? wifiOnly,
  }) => ReelDraft(
    path: path ?? this.path,
    filename: filename,
    contentType: contentType,
    size: size,
    caption: caption ?? this.caption,
    visibility: visibility ?? this.visibility,
    wifiOnly: wifiOnly ?? this.wifiOnly,
  );
}

/// One reel until it is published. Saved after every step, so it continues
/// where it stopped after the app restarts.
class ReelUploadJob {
  const ReelUploadJob({
    required this.id,
    required this.draft,
    this.kept = false,
    this.session,
    this.reelId,
    this.doneParts = const {},
    this.finalized = false,
    this.replaces = const {},
  });
  final String id;

  /// Once [kept], its path is only a name inside `ReelFiles`' folder.
  final ReelDraft draft;
  final bool kept;
  final ReelUploadSession? session;

  /// The saved reel (`POST /reels`), still processing.
  final String? reelId;

  /// Indexes of the parts storage confirmed.
  final Set<int> doneParts;

  /// The server has the whole video and publishes the reel by itself.
  final bool finalized;

  /// Failed reels this upload replaces; deleted once the new one is saved.
  final Set<String> replaces;

  bool get allSent =>
      session != null && doneParts.length == session!.partUrls.length;

  int lengthOf(int part) =>
      math.min(session!.partSize, draft.size - part * session!.partSize);

  ReelUploadJob copyWith({
    ReelDraft? draft,
    bool? kept,
    String? reelId,
    Set<int>? doneParts,
    bool? finalized,
    Set<String>? replaces,
  }) => ReelUploadJob(
    id: id,
    draft: draft ?? this.draft,
    kept: kept ?? this.kept,
    session: session,
    reelId: reelId ?? this.reelId,
    doneParts: Set.unmodifiable(doneParts ?? this.doneParts),
    finalized: finalized ?? this.finalized,
    replaces: Set.unmodifiable(replaces ?? this.replaces),
  );

  ReelUploadJob started(ReelUploadSession session) => ReelUploadJob(
    id: id,
    draft: draft,
    kept: kept,
    session: session,
    replaces: replaces,
  );

  /// Forgets the upload; the next run asks for new links and saves a new reel.
  ReelUploadJob restarted() => ReelUploadJob(
    id: id,
    draft: draft,
    kept: kept,
    replaces: Set.unmodifiable({...replaces, ?reelId}),
  );

  Map<String, dynamic> toJson() => {
    'v': _version,
    'id': id,
    'path': draft.path,
    'filename': draft.filename,
    'content_type': draft.contentType,
    'size': draft.size,
    'caption': draft.caption,
    'visibility': draft.visibility,
    'wifi_only': draft.wifiOnly,
    'kept': kept,
    'session': session?.toJson(),
    'reel_id': reelId,
    'done_parts': doneParts.toList(),
    'finalized': finalized,
    'replaces': replaces.toList(),
  };

  static const _version = 2;

  /// Null for anything unreadable: an old job must never break the app.
  static ReelUploadJob? tryParse(Object? json) {
    try {
      final map = json as Map;
      if (map['v'] != _version) return null;
      final size = map['size'] as int;
      return ReelUploadJob(
        id: map['id'] as String,
        draft: ReelDraft(
          path: map['path'] as String,
          filename: map['filename'] as String,
          contentType: map['content_type'] as String,
          size: size,
          caption: map['caption'] as String,
          visibility: map['visibility'] as String,
          wifiOnly: map['wifi_only'] == true,
        ),
        kept: map['kept'] as bool,
        session: map['session'] == null
            ? null
            : ReelUploadSession.fromJson(map['session'], size: size),
        reelId: map['reel_id'] as String?,
        doneParts: {...(map['done_parts'] as List).cast<int>()},
        finalized: map['finalized'] as bool,
        replaces: {...(map['replaces'] as List).cast<String>()},
      );
    } catch (_) {
      return null;
    }
  }
}
