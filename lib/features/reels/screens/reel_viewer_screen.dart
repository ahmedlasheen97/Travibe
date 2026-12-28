import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/navigation/app_cubits.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/features/comments/data/comments_repo.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/cubit/reels_list_cubit.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/reels/screens/reel_pending_screen.dart';
import 'package:travibe/features/reels/widgets/reel_pager.dart';
import 'package:travibe/features/reels/widgets/reel_top_bar.dart';

/// Reels on their own page: one (shared post, notification, saved) or a
/// profile's [list], starting at [reel].
class ReelViewerScreen extends StatefulWidget {
  const ReelViewerScreen({
    super.key,
    required this.reel,
    this.list,
    this.repo,
    this.comments,
    this.openComments = false,
    this.highlightCommentId,
    this.highlightParentId,
  });
  final PostModel reel;

  /// Borrowed from the screen below; keeps loading while swiping.
  final ReelsListCubit? list;
  final ReelsRepo? repo;
  final CommentsRepo? comments;

  /// For a notification about a comment.
  final bool openComments;
  final int? highlightCommentId, highlightParentId;

  static Future<void> open(
    BuildContext context, {
    required PostModel reel,
    ReelsListCubit? list,
    CommentsRepo? comments,
  }) {
    if (int.tryParse(reel.id) == null) return Future.value();
    if (!reel.isPublished) {
      return ReelPendingScreen.open(context, reel: reel, repo: list?.repo);
    }
    final provide = captureAppCubits(context);
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: RouteSettings(name: 'reel/${reel.id}'),
        builder: (_) => provide(
          ReelViewerScreen(reel: reel, list: list, comments: comments),
        ),
      ),
    );
  }

  @override
  State<ReelViewerScreen> createState() => _ReelViewerScreenState();
}

class _ReelViewerScreenState extends State<ReelViewerScreen> {
  late final _repo = widget.list?.repo ?? widget.repo ?? ReelsRepo();
  bool _closing = false;

  /// Deleted, hidden or blocked: nothing left to show.
  void _close() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(Navigator.of(context).maybePop());
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    // The comments keyboard must not resize the video behind it.
    resizeToAvoidBottomInset: false,
    body: Stack(
      children: [
        SafeArea(
          top: false,
          child: widget.list == null
              ? _pager(context, [widget.reel])
              : BlocBuilder(
                  bloc: widget.list!,
                  builder: (context, _) =>
                      _pager(context, widget.list!.state.items),
                ),
        ),
        const Align(
          alignment: Alignment.topCenter,
          child: ReelTopBar(leading: BackButtonWidget()),
        ),
      ],
    ),
  );

  Widget _pager(BuildContext context, List<PostModel> all) {
    final list = widget.list;
    final reels = visibleReels(context, [
      for (final reel in all)
        if (reel.isPublished) reel,
    ], dropHidden: list == null);
    if (reels.isEmpty) {
      _close();
      return const SizedBox.expand();
    }
    final start = reels.indexWhere((reel) => reel.id == widget.reel.id);
    return ReelPager(
      reels: reels,
      repo: _repo,
      initialIndex: start < 0 ? 0 : start,
      comments: widget.comments,
      hasMore: list?.state.hasMore ?? false,
      moreError: list?.state.paginationError?.message,
      onRetryMore: () => unawaited(list?.more(retry: true)),
      onNearEnd: list == null ? null : () => unawaited(list.more()),
      openComments: widget.openComments,
      highlightCommentId: widget.highlightCommentId,
      highlightParentId: widget.highlightParentId,
    );
  }
}
