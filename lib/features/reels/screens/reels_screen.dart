import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/cubit/cursor_list_cubit.dart';
import 'package:travibe/core/navigation/bottom_nav_visibility.dart';
import 'package:travibe/core/widgets/error_retry_view.dart';
import 'package:travibe/core/widgets/travibe_loading_indicator.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/likes/data/likes_repo.dart';
import 'package:travibe/features/reels/cubit/reels_list_cubit.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/reels/widgets/reel_pager.dart';
import 'package:travibe/features/reels/widgets/reel_top_bar.dart';
import 'package:travibe/l10n/l10n.dart';

/// The Reels tab. Figma's "Following" list waits for its endpoint
/// (docs/BACKEND_REQUESTS.md).
class ReelsScreen extends StatefulWidget {
  const ReelsScreen({
    super.key,
    this.repo,
    this.likers,
    this.refreshSignal,
    this.onCreate,
  });
  final ReelsRepo? repo;
  final LikesRepo? likers;

  /// The tab was tapped again: back to the first reel, and reload.
  final ValueListenable<int>? refreshSignal;
  final VoidCallback? onCreate;

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  late final _reels = ReelsListCubit.feed(
    repo: widget.repo,
    follows: context.read<FollowCubit?>(),
  );

  @override
  void initState() {
    super.initState();
    widget.refreshSignal?.addListener(_refresh);
    unawaited(_reels.load());
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_refresh);
    unawaited(_reels.close());
    super.dispose();
  }

  Future<void> _refresh() => _reels.refresh();

  void _changed(BuildContext context, CursorListState<PostModel> state) {
    final error = state.error;
    if (error == null || state.items.isEmpty || state.refreshing) return;
    TravibeToast.show(context, TravibeToastData.error(error.message));
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black,
    // Swiping between reels must not hide the bottom bar.
    child: NotificationListener<ScrollNotification>(
      onNotification: (_) => true,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(
              bottom: BottomNavScope.bottomInsetOf(context),
            ),
            child: BlocConsumer<ReelsListCubit, CursorListState<PostModel>>(
              bloc: _reels,
              listenWhen: (a, b) => !identical(a.error, b.error),
              listener: _changed,
              builder: _content,
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ReelTopBar(
              title: context.l10n.tabReels,
              leading: widget.onCreate == null
                  ? null
                  : ReelGlassButton(
                      key: const ValueKey('reels-create'),
                      icon: 'icons/camera.svg',
                      tooltip: context.l10n.createReel,
                      onTap: widget.onCreate,
                    ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _content(BuildContext context, CursorListState<PostModel> state) {
    final reels = visibleReels(context, state.items);
    if (reels.isNotEmpty) {
      return ReelPager(
        reels: reels,
        repo: _reels.repo,
        likers: widget.likers,
        toFirst: widget.refreshSignal,
        onNearEnd: () => unawaited(_reels.more()),
        onRefresh: _refresh,
      );
    }
    // Everything loaded so far was hidden: look further.
    if (state.status == CursorListStatus.loaded &&
        state.hasMore &&
        state.paginationError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_reels.more());
      });
    } else if (state.error ?? state.paginationError case final error?) {
      return ErrorRetryView(
        message: error.message,
        onRetry: () => unawaited(_reels.load()),
      );
    } else if (state.status == CursorListStatus.loaded && !state.refreshing) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.noReelsYet,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.beFirstToShareReel,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      );
    }
    return const Center(child: TravibeLoadingIndicator());
  }
}
