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
    this.reelId,
    this.videoPath,
    this.caption = '',
    this.size = 0,
    this.wifiOnly = false,
  });
  final String id;
  final ReelJobPhase phase;

  /// 0..1 while uploading.
  final double progress;

  /// Why it failed.
  final String message;

  /// False when only a new video can help.
  final bool canRetry;

  /// The saved reel, once the server knows it.
  final String? reelId;

  /// The video on this phone; null when it is gone.
  final String? videoPath;
  final String caption;

  /// Of the video, in bytes.
  final int size;
  final bool wifiOnly;

  /// Nothing was sent yet, and mobile data may not be used.
  bool get waitingForWifi =>
      wifiOnly && phase == ReelJobPhase.uploading && progress == 0;
}

class ReelUploadState {
  ReelUploadState({
    Iterable<ReelJobStatus> jobs = const [],
    this.published,
    this.publishedRevision = 0,
    Set<String> deleted = const {},
  }) : jobs = List.unmodifiable(jobs),
       deleted = Set.unmodifiable(deleted);

  /// Oldest first.
  final List<ReelJobStatus> jobs;

  /// The last reel that went live; [publishedRevision] grows with each one.
  final PostModel? published;
  final int publishedRevision;

  /// Reels deleted here: discarded, or replaced by a new try.
  final Set<String> deleted;

  ReelJobStatus? ofReel(String reelId) =>
      jobs.where((job) => job.reelId == reelId).firstOrNull;
}
