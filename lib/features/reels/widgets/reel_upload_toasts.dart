import 'dart:async';

import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/widgets/reel_upload_toast.dart';
import 'package:travibe/l10n/l10n.dart';

/// Keeps Root's toasts in step with this phone's reel uploads.
class ReelUploadToasts {
  ReelUploadToasts({
    required this.toasts,
    required this.onCheck,
    required this.onRetry,
    required this.onContinue,
    required this.onDiscard,
  });
  final TravibeToastController toasts;

  /// Asks once what became of an uploaded reel.
  final void Function(String jobId) onCheck;
  final void Function(ReelJobStatus job) onRetry, onContinue, onDiscard;

  /// Processing can take hours: its toast stays this long at most, then only
  /// My Reels shows it.
  static const processingFor = Duration(seconds: 60);

  /// When a processing toast asks for the result, for phones that get no push.
  static const checksAt = [
    Duration(seconds: 10),
    Duration(seconds: 25),
    Duration(seconds: 45),
    processingFor,
  ];

  /// Jobs with an uploading or failed toast.
  final _shown = <String>{};

  /// Jobs with a processing toast, and what it still has to do.
  final _processing = <String, List<Timer>>{};
  int _published = 0;

  static String _key(String jobId) => 'reel-upload-$jobId';
  static String _processingKey(String jobId) => 'reel-processing-$jobId';

  void update(ReelUploadState state) {
    final shown = <String>{}, processing = <String>{};
    for (final job in state.jobs) {
      if (job.phase == ReelJobPhase.processing) {
        processing.add(job.id);
        // Only for an upload that just ended, not one found at the start.
        if (_shown.contains(job.id)) _showProcessing(job.id);
        continue;
      }
      shown.add(job.id);
      toasts.setSticky(
        _key(job.id),
        reelUploadToast(
          job,
          onRetry: () => onRetry(job),
          onContinue: () => onContinue(job),
          onDiscard: () => onDiscard(job),
        ),
      );
    }
    for (final id in _shown.difference(shown)) {
      toasts.setSticky(_key(id), null);
    }
    _shown
      ..clear()
      ..addAll(shown);
    _processing.keys
        .where((id) => !processing.contains(id))
        .toList()
        .forEach(_hideProcessing);
    if (state.publishedRevision > _published) {
      toasts.show(TravibeToastData.success(L10n.current.reelPublished));
    }
    _published = state.publishedRevision;
  }

  void _showProcessing(String id) {
    _hideProcessing(id);
    _processing[id] = [
      for (final at in checksAt) Timer(at, () => onCheck(id)),
      Timer(processingFor, () => _hideProcessing(id)),
    ];
    toasts.setSticky(
      _processingKey(id),
      TravibeToastData.info(
        L10n.current.reelProcessing,
        leading: const AppSpinner(),
        onSwipe: () => _hideProcessing(id),
      ),
    );
  }

  void _hideProcessing(String id) {
    final timers = _processing.remove(id);
    if (timers == null) return;
    for (final timer in timers) {
      timer.cancel();
    }
    toasts.setSticky(_processingKey(id), null);
  }

  void dispose() {
    for (final timer in _processing.values.expand((timers) => timers)) {
      timer.cancel();
    }
    _processing.clear();
  }
}
