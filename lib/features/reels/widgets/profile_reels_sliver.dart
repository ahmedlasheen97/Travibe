import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/cubit/cursor_list_cubit.dart';
import 'package:travibe/core/media/app_image_cache.dart';
import 'package:travibe/core/widgets/display_sized_image.dart';
import 'package:travibe/core/widgets/upload_progress_ring.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/profile/widgets/profile_empty_state.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/cubit/reels_list_cubit.dart';
import 'package:travibe/features/reels/screens/reel_viewer_screen.dart';
import 'package:travibe/features/reels/widgets/reel_page.dart';
import 'package:travibe/features/reels/widgets/reel_pager.dart';
import 'package:travibe/features/reels/widgets/reel_upload_toast.dart';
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
        final reels = visibleReels(context, state.items, dropHidden: false);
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
                  return _ReelTile(
                    key: ValueKey('profile-reel-${reel.id}'),
                    reel: reel,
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
                    child: Center(child: CircularProgressIndicator()),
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

class _ReelTile extends StatelessWidget {
  const _ReelTile({super.key, required this.reel, required this.onTap});
  final PostModel reel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final thumbnail = reelThumbnail(reel);
    return Semantics(
      button: true,
      label: context.l10n.openReel,
      child: GestureDetector(
        onTap: onTap,
        child: _Tile(
          child: thumbnail == null
              ? const Icon(Icons.play_arrow_rounded, color: Colors.white54)
              : LayoutBuilder(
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
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white54,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// A reel that is not live yet. A failed one retries, or is discarded when
/// only a new video can help.
class _JobTile extends StatelessWidget {
  const _JobTile({required this.job});
  final ReelJobStatus job;

  Future<void> _tap(BuildContext context) async {
    final uploads = context.read<ReelUploadCubit>();
    if (job.canRetry) return uploads.retry(job.id);
    if (await showDiscardReelDialog(context)) uploads.discard(job.id);
  }

  @override
  Widget build(BuildContext context) {
    final failed = job.phase == ReelJobPhase.failed;
    final label = switch (job.phase) {
      ReelJobPhase.uploading => context.l10n.uploadingYourReel,
      ReelJobPhase.processing => context.l10n.reelProcessingShort,
      ReelJobPhase.failed =>
        job.canRetry ? context.l10n.commonRetry : context.l10n.commonDiscard,
    };
    return GestureDetector(
      key: ValueKey('reel-job-${job.id}'),
      onTap: failed ? () => unawaited(_tap(context)) : null,
      child: _Tile(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (failed)
                const Icon(Icons.error_outline, color: Colors.white70)
              else
                SizedBox.square(
                  dimension: 24,
                  child: UploadProgressRing(
                    progress: job.phase == ReelJobPhase.uploading
                        ? job.progress
                        : 0,
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
