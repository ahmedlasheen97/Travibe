import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/navigation/app_cubits.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/home/cubit/post_activity_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/reels/widgets/reel_file_video.dart';
import 'package:travibe/features/reels/widgets/reel_upload_toast.dart';
import 'package:travibe/l10n/l10n.dart';

/// The author's own reel before it is published: the video on this phone, its
/// status, "Try again" and Delete. Nobody else sees it, so there is nothing to
/// like, comment on or share.
class ReelPendingScreen extends StatefulWidget {
  const ReelPendingScreen({super.key, this.jobId, this.reel, this.repo})
    : assert(jobId != null || reel != null);

  /// An upload of this phone; else [reel] comes from another one.
  final String? jobId;
  final PostModel? reel;
  final ReelsRepo? repo;

  static Future<void> open(
    BuildContext context, {
    String? jobId,
    PostModel? reel,
    ReelsRepo? repo,
  }) {
    final provide = captureAppCubits(context);
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: RouteSettings(name: 'reel-pending/${reel?.id ?? jobId}'),
        builder: (_) =>
            provide(ReelPendingScreen(jobId: jobId, reel: reel, repo: repo)),
      ),
    );
  }

  @override
  State<ReelPendingScreen> createState() => _ReelPendingScreenState();
}

class _ReelPendingScreenState extends State<ReelPendingScreen> {
  late final _uploads = context.read<ReelUploadCubit?>();
  late final _activity = context.read<PostActivityCubit?>();
  late final String? _jobId =
      widget.jobId ??
      switch (widget.reel?.id) {
        final id? => _uploads?.state.ofReel(id)?.id,
        null => null,
      };
  bool _busy = false, _closing = false;

  Future<void> _delete() async {
    if (_busy) return;
    final confirmed = await showGlassConfirmDialog(
      context,
      title: context.l10n.deleteThisReel,
      message: context.l10n.deletedReelCantBeRestored,
      confirmLabel: context.l10n.commonDelete,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    ApiError? error;
    if (_jobId case final job?) {
      error = await _uploads!.discard(job);
    } else {
      try {
        await (widget.repo ?? ReelsRepo()).delete(widget.reel!.id);
        _activity?.postDeleted(widget.reel!.id);
      } on ApiError catch (failure) {
        error = failure;
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      TravibeToast.show(context, TravibeToastData.error(error.message));
    } else {
      _close();
    }
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(Navigator.of(context).maybePop());
    });
  }

  @override
  Widget build(BuildContext context) {
    final uploads = _uploads;
    if (_jobId == null || uploads == null) return _page(null);
    return BlocBuilder<ReelUploadCubit, ReelUploadState>(
      bloc: uploads,
      builder: (context, state) {
        final job = state.jobs.where((job) => job.id == _jobId).firstOrNull;
        // Published or deleted: nothing pending is left to show.
        if (job == null) _close();
        return _page(job);
      },
    );
  }

  Widget _page(ReelJobStatus? job) {
    final l10n = context.l10n;
    final failed = job != null
        ? job.phase == ReelJobPhase.failed
        : widget.reel?.status == PostStatus.failed;
    final caption = (job?.caption ?? widget.reel?.content ?? '').trim();
    final status = switch (job?.phase) {
      ReelJobPhase.uploading =>
        job!.paused ? l10n.reelUploadPaused : l10n.uploadingYourReel,
      _ when !failed => l10n.reelProcessing,
      _ =>
        job == null || job.message.isEmpty
            ? l10n.couldntPublishReel
            : job.message,
    };
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (job?.videoPath case final path?)
            ReelFileVideo(key: ValueKey(path), path: path)
          else
            Center(
              child: Icon(
                failed ? Icons.error_outline : Icons.hourglass_empty_rounded,
                size: 56,
                color: Colors.white54,
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const BackButtonWidget(),
                      IconButton(
                        key: const ValueKey('reel-pending-delete'),
                        tooltip: l10n.deleteReel,
                        onPressed: _busy ? null : _delete,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    key: const ValueKey('reel-pending-status'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: AppSizes.adaptiveFont(14),
                        height: 1.5,
                      ),
                    ),
                  ),
                  if (caption.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      caption,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: AppSizes.adaptiveFont(16),
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (job?.paused == true) ...[
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const ValueKey('reel-continue-mobile'),
                      onPressed: _busy
                          ? null
                          : () => _uploads!.continueOnMobileData(job!.id),
                      style: FilledButton.styleFrom(
                        backgroundColor: DarkColors.primaryColor,
                        foregroundColor: DarkColors.whiteColor,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: Text(l10n.continueOnMobileData),
                    ),
                  ],
                  if (failed && job?.canRetry == true) ...[
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const ValueKey('reel-try-again'),
                      onPressed: _busy
                          ? null
                          : () => retryReel(context, _uploads!, job!),
                      style: FilledButton.styleFrom(
                        backgroundColor: DarkColors.primaryColor,
                        foregroundColor: DarkColors.whiteColor,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: Text(l10n.tryAgainAction),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
