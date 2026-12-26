part of 'reel_upload_cubit.dart';

enum ReelJobPhase { uploading, processing, failed }

/// What the UI shows for one unfinished reel.
class ReelJobStatus {
  const ReelJobStatus({
    required this.id,
    required this.phase,
    this.progress = 0,
    this.message = '',
    this.canRetry = false,
  });
  final String id;
  final ReelJobPhase phase;

  /// 0..1 while uploading.
  final double progress;

  /// Why it failed.
  final String message;

  /// False when only a new video can help.
  final bool canRetry;
}

class ReelUploadState {
  ReelUploadState({
    Iterable<ReelJobStatus> jobs = const [],
    this.published,
    this.publishedRevision = 0,
  }) : jobs = List.unmodifiable(jobs);

  /// Oldest first.
  final List<ReelJobStatus> jobs;

  /// The last reel that went live; [publishedRevision] grows with each one.
  final PostModel? published;
  final int publishedRevision;
}
