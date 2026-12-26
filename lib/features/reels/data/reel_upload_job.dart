import 'package:travibe/features/reels/data/reel_upload_session.dart';

/// A checked video plus its caption, ready to upload.
class ReelDraft {
  const ReelDraft({
    required this.path,
    required this.filename,
    required this.contentType,
    required this.size,
    this.caption = '',
  });
  final String path, filename, contentType, caption;
  final int size;

  ReelDraft withCaption(String caption) => ReelDraft(
    path: path,
    filename: filename,
    contentType: contentType,
    size: size,
    caption: caption,
  );
}

enum ReelStage { uploading, processing }

/// One reel on its way to being published. Saved after every step, so it
/// continues where it stopped after the app restarts.
class ReelUploadJob {
  const ReelUploadJob({
    required this.id,
    required this.draft,
    this.stage = ReelStage.uploading,
    this.session,
    this.doneParts = const {},
  });
  final String id;
  final ReelDraft draft;
  final ReelStage stage;
  final ReelUploadSession? session;

  /// Indexes of the parts storage confirmed.
  final Set<int> doneParts;

  ReelUploadJob started(ReelUploadSession session) =>
      ReelUploadJob(id: id, draft: draft, session: session);

  /// Forgets the upload; the next run asks for new links.
  ReelUploadJob restarted() => ReelUploadJob(id: id, draft: draft);

  ReelUploadJob withParts(Set<int> parts) => ReelUploadJob(
    id: id,
    draft: draft,
    session: session,
    doneParts: Set.unmodifiable(parts),
  );

  ReelUploadJob processing() => ReelUploadJob(
    id: id,
    draft: draft,
    session: session,
    doneParts: doneParts,
    stage: ReelStage.processing,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'path': draft.path,
    'filename': draft.filename,
    'content_type': draft.contentType,
    'size': draft.size,
    'caption': draft.caption,
    'stage': stage.name,
    'session': session?.toJson(),
    'done_parts': doneParts.toList(),
  };

  /// Null for anything unreadable: an old job must never break the app.
  static ReelUploadJob? tryParse(Object? json) {
    try {
      final map = json as Map;
      final size = map['size'] as int;
      return ReelUploadJob(
        id: map['id'] as String,
        draft: ReelDraft(
          path: map['path'] as String,
          filename: map['filename'] as String,
          contentType: map['content_type'] as String,
          size: size,
          caption: map['caption'] as String,
        ),
        stage: ReelStage.values.byName(map['stage'] as String),
        session: map['session'] == null
            ? null
            : ReelUploadSession.fromJson(map['session'], size: size),
        doneParts: {...(map['done_parts'] as List).cast<int>()},
      );
    } catch (_) {
      return null;
    }
  }
}
