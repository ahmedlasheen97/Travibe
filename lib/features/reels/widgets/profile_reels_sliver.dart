import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/cubit/cursor_list_cubit.dart';
import 'package:travibe/core/media/app_image_cache.dart';
import 'package:travibe/core/widgets/display_sized_image.dart';
import 'package:travibe/core/widgets/upload_progress_ring.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/profile/widgets/profile_empty_state.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/cubit/reels_list_cubit.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/reels/screens/reel_pending_screen.dart';
import 'package:travibe/features/reels/screens/reel_viewer_screen.dart';
import 'package:travibe/features/reels/widgets/reel_file_video.dart';
import 'package:travibe/features/reels/widgets/reel_page.dart';
import 'package:travibe/features/reels/widgets/reel_pager.dart';
import 'package:travibe/l10n/l10n.dart';

/// Figma "my Profile - reels": three columns, my unfinished reels first. The
/// view count waits for the backend (docs/BACKEND_REQUESTS.md).
class ProfileReelsSliver extends StatefulWidget {
  const ProfileReelsSliver({
    super.key,
    required this.owner,
    this.showLoadingIndicators = true,
    this.bottomInset = 0,
  });
  final bool owner, showLoadingIndicators;

  /// Root's bottom nav clearance; this tab owns it (see Profile).
  final double bottomInset;

  @override
  State<ProfileReelsSliver> createState() => _ProfileReelsSliverState();
}

class _ProfileReelsSliverState extends State<ProfileReelsSliver> {
  late final _reels = context.read<ReelsListCubit>();

  @override
  void initState() {
    super.initState();
    if (_reels.state.status == CursorListStatus.initial) {
      unawaited(_reels.load());
    }
    if (widget.owner) context.read<ReelUploadCubit?>()?.refresh();
  }

  Widget _message(String text, VoidCallback retry) => Column(
    children: [
      Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white70),
      ),
      TextButton(onPressed: retry, child: Text(context.l10n.commonRetry)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final jobs = widget.owner
        ? context.watch<ReelUploadCubit?>()?.state.jobs ??
              const <ReelJobStatus>[]
        : const <ReelJobStatus>[];
    return BlocBuilder<ReelsListCubit, CursorListState<PostModel>>(
      builder: (context, state) {
        final uploading = {for (final job in jobs) ?job.reelId};
        final reels = [
          for (final reel in visibleReels(
            context,
            state.items,
            dropHidden: false,
          ))
            // An upload of this phone has its own tile.
            if (!uploading.contains(reel.id)) reel,
        ];
        final loading =
            state.status == CursorListStatus.initial ||
            state.status == CursorListStatus.loading;
        if (reels.isEmpty &&
            jobs.isEmpty &&
            !loading &&
            !state.hasMore &&
            state.error == null) {
          return ProfileEmptyStateSliver(
            asset: 'assets/images/profile/emptypost.png',
            title: context.l10n.noReelsYet,
            description: widget.owner ? null : context.l10n.reelsWillAppearHere,
            bottomInset: widget.bottomInset,
          );
        }
        return SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSizes.pw20,
            AppSizes.ph16,
            AppSizes.pw20,
            AppSizes.ph16 + widget.bottomInset,
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              if (state.error case final error?)
                SliverToBoxAdapter(
                  child: _message(
                    error.message,
                    () => unawaited(_reels.load()),
                  ),
                ),
              SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 12,
                  childAspectRatio: 111 / 191,
                ),
                itemCount: jobs.length + reels.length,
                itemBuilder: (context, index) {
                  if (index < jobs.length) return _JobTile(job: jobs[index]);
                  final reel = reels[index - jobs.length];
                  if (index >= jobs.length + reels.length - 6) _loadMore();
                  if (!reel.isPublished) {
                    return _PendingTile(
                      key: ValueKey('profile-reel-${reel.id}'),
                      failed: reel.status == PostStatus.failed,
                      onTap: () => ReelPendingScreen.open(
                        context,
                        reel: reel,
                        repo: _reels.repo,
                      ),
                    );
                  }
                  return _ReelTile(
                    key: ValueKey('profile-reel-${reel.id}'),
                    reel: reel,
                    repo: _reels.repo,
                    onTap: () => ReelViewerScreen.open(
                      context,
                      reel: reel,
                      list: _reels,
                    ),
                  );
                },
              ),
              if ((loading || state.loadingMore) &&
                  widget.showLoadingIndicators)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: AppSpinner()),
                  ),
                ),
              if (state.paginationError case final error?)
                SliverToBoxAdapter(
                  child: _message(
                    error.message,
                    () => unawaited(_reels.more(retry: true)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _loadMore() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) unawaited(_reels.more());
  });
}

class _Tile extends StatelessWidget {
  const _Tile({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: ColoredBox(color: const Color(0xFF1F1F1F), child: child),
  );
}

class _ReelTile extends StatefulWidget {
  const _ReelTile({
    super.key,
    required this.reel,
    required this.repo,
    required this.onTap,
  });
  final PostModel reel;
  final ReelsRepo repo;
  final VoidCallback onTap;

  @override
  State<_ReelTile> createState() => _ReelTileState();
}

class _ReelTileState extends State<_ReelTile> {
  late String? _thumbnail = reelThumbnail(widget.reel);
  bool _renewed = false;

  @override
  void didUpdateWidget(_ReelTile old) {
    super.didUpdateWidget(old);
    final next = reelThumbnail(widget.reel);
    if (next == reelThumbnail(old.reel)) return;
    _thumbnail = next;
    _renewed = false;
  }

  /// Signed links expire after a few hours: ask for a new one, once.
  Future<void> _renew() async {
    if (_renewed) return;
    _renewed = true;
    try {
      final reel = await widget.repo.reel(widget.reel.id);
      if (mounted) setState(() => _thumbnail = reelThumbnail(reel));
    } catch (_) {
      // The play icon stays.
    }
  }

  static const _placeholder = Icon(
    Icons.play_arrow_rounded,
    color: Colors.white54,
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: context.l10n.openReel,
    child: GestureDetector(
      onTap: widget.onTap,
      child: _Tile(
        child: switch (_thumbnail) {
          null => _placeholder,
          final thumbnail => LayoutBuilder(
            builder: (context, box) => Image(
              image: DisplaySizedImage.of(
                context,
                appNetworkImage(thumbnail),
                logicalWidth: box.maxWidth,
                logicalHeight: box.maxHeight,
              ),
              fit: BoxFit.cover,
              width: box.maxWidth,
              height: box.maxHeight,
              errorBuilder: (_, _, _) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => unawaited(_renew()),
                );
                return _placeholder;
              },
            ),
          ),
        },
      ),
    ),
  );
}

/// An upload of this phone, until its reel is live.
class _JobTile extends StatelessWidget {
  const _JobTile({required this.job});
  final ReelJobStatus job;

  @override
  Widget build(BuildContext context) => _PendingTile(
    key: ValueKey('reel-job-${job.id}'),
    failed: job.phase == ReelJobPhase.failed,
    uploading: job.phase == ReelJobPhase.uploading ? job.progress : null,
    waitingForWifi: job.paused,
    videoPath: job.videoPath,
    onTap: () => ReelPendingScreen.open(context, jobId: job.id),
  );
}

class _PendingTile extends StatelessWidget {
  const _PendingTile({
    super.key,
    required this.failed,
    this.uploading,
    this.waitingForWifi = false,
    this.videoPath,
    required this.onTap,
  });
  final bool failed;

  /// 0..1, null once everything is sent.
  final double? uploading;
  final bool waitingForWifi;
  final String? videoPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: _Tile(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (videoPath case final path?)
              ReelFileVideo(key: ValueKey(path), path: path, play: false),
            const ColoredBox(color: Colors.black45),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (failed)
                    const Icon(Icons.error_outline, color: Colors.white)
                  else
                    SizedBox.square(
                      dimension: 24,
                      child: UploadProgressRing(progress: uploading ?? 0),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    failed
                        ? context.l10n.reelFailedShort
                        : waitingForWifi
                        ? context.l10n.reelWaitingForWifi
                        : uploading != null
                        ? context.l10n.uploadingYourReel
                        : context.l10n.reelProcessingShort,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
