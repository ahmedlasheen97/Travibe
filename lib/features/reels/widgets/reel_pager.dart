import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/reels/widgets/reel_top_bar.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/calls/widgets/call_host.dart';
import 'package:travibe/features/comments/data/comments_repo.dart';
import 'package:travibe/features/comments/screens/comments_screen.dart';
import 'package:travibe/features/home/cubit/hidden_posts_cubit.dart';
import 'package:travibe/features/home/cubit/post_activity_cubit.dart';
import 'package:travibe/features/home/cubit/posts_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/likes/cubit/likes_cubit.dart';
import 'package:travibe/features/likes/data/like_model.dart';
import 'package:travibe/features/likes/data/likes_repo.dart';
import 'package:travibe/features/likes/widgets/liked_by_sheet.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/reels/playback/reel_playback.dart';
import 'package:travibe/features/reels/widgets/reel_actions.dart';
import 'package:travibe/features/reels/widgets/reel_page.dart';
import 'package:travibe/features/reels/widgets/reel_skeleton.dart';
import 'package:travibe/core/widgets/error_retry_view.dart';
import 'package:travibe/features/saved/cubit/saves_cubit.dart';
import 'package:travibe/features/shares/widgets/send_post_sheet.dart';

/// [reels] without the ones the viewer deleted, whose author they blocked or,
/// with [dropHidden], that they hid. Rebuilds [context] when that changes.
/// Hiding applies to feeds only: a profile still lists the reel.
List<PostModel> visibleReels(
  BuildContext context,
  List<PostModel> reels, {
  bool dropHidden = true,
}) {
  final deleted = context.select<PostActivityCubit?, Set<String>>(
    (cubit) => cubit?.state.deleted ?? const {},
  );
  final hidden = context.select<HiddenPostsCubit?, Set<String>>(
    (cubit) => cubit?.state.hidden ?? const {},
  );
  final blocks = context.watch<BlockCubit?>()?.state;
  return [
    for (final reel in reels)
      if (!deleted.contains(reel.id) &&
          !(dropHidden && hidden.contains(reel.id)) &&
          blocks?.isBlocked(reel.user.id) != true)
        reel,
  ];
}

/// Full-screen vertical reels: one plays, its neighbours are preloaded.
/// [reels] must not be empty.
class ReelPager extends StatefulWidget {
  const ReelPager({
    super.key,
    required this.reels,
    required this.repo,
    this.initialIndex = 0,
    this.onNearEnd,
    this.onRefresh,
    this.refreshing = false,
    this.hasMore = false,
    this.moreError,
    this.onRetryMore,
    this.toFirst,
    this.comments,
    this.likers,
    this.openComments = false,
    this.highlightCommentId,
    this.highlightParentId,
  });
  final List<PostModel> reels;
  final ReelsRepo repo;
  final int initialIndex;
  final VoidCallback? onNearEnd;
  final RefreshCallback? onRefresh;
  final bool refreshing;

  /// Whether a page after the last reel stands for the ones still to load. It
  /// shows [moreError] with [onRetryMore] when they could not.
  final bool hasMore;
  final String? moreError;
  final VoidCallback? onRetryMore;

  /// Fires when the list should return to its first reel.
  final Listenable? toFirst;
  final CommentsRepo? comments;
  final LikesRepo? likers;

  /// Opens the comments of the first shown reel (a notification about one).
  final bool openComments;
  final int? highlightCommentId, highlightParentId;

  @override
  State<ReelPager> createState() => _ReelPagerState();
}

class _ReelPagerState extends State<ReelPager> with WidgetsBindingObserver {
  final _preferences = PreferencesManager();
  late final _session = _preferences.sessionRevision;
  late final _borrowedLikes = context.read<LikesCubit?>();
  late final _borrowedSaves = context.read<SavesCubit?>();
  late final _likes = _borrowedLikes ?? LikesCubit();
  late final _saves = _borrowedSaves ?? SavesCubit();
  late final _activity = context.read<PostActivityCubit?>();
  late final PostsCubit _mutations;
  late final _playback = ReelPlayback(renew: widget.repo.reel);
  late int _index = widget.initialIndex.clamp(0, widget.reels.length - 1);
  late final _pages = PageController(initialPage: _index);
  ValueNotifier<bool>? _call;
  bool _foreground = true, _onScreen = true, _busy = false;

  /// On the page after the last reel; [_index] stays on that reel.
  bool _atEnd = false;

  bool get _signedIn =>
      _preferences.hasSession && _session == _preferences.sessionRevision;

  @override
  void initState() {
    super.initState();
    _mutations = PostsCubit(likes: _likes, saves: _saves, activity: _activity);
    WidgetsBinding.instance.addObserver(this);
    _preferences.addListener(_updateActive);
    widget.toFirst?.addListener(_showFirst);
    _playback.show(widget.reels, _index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _checkEnd();
      if (widget.openComments) unawaited(_comments(widget.reels[_index]));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Off on another tab and under an opaque route, but not under a sheet.
    _onScreen = TickerMode.valuesOf(context).enabled;
    final call = CallScope.maybeOf(context)?.bannerVisible;
    if (!identical(call, _call)) {
      _call?.removeListener(_updateActive);
      _call = call?..addListener(_updateActive);
    }
    _updateActive();
  }

  @override
  void didUpdateWidget(ReelPager old) {
    super.didUpdateWidget(old);
    if (old.toFirst != widget.toFirst) {
      old.toFirst?.removeListener(_showFirst);
      widget.toFirst?.addListener(_showFirst);
    }
    // Stay on the same reel when others are added or removed before it.
    final current = old.reels[_index.clamp(0, old.reels.length - 1)].id;
    final at = widget.reels.indexWhere((reel) => reel.id == current);
    var next = at >= 0 ? at : _index.clamp(0, widget.reels.length - 1);
    final shown = _atEnd ? old.reels.length : _index;
    if (_atEnd) {
      if (next + 1 < widget.reels.length) {
        next++; // The next reel takes the place of the loading page.
        _atEnd = false;
      } else {
        next = widget.reels.length - 1;
        _atEnd = widget.hasMore;
      }
    }
    _index = next;
    final page = _atEnd ? widget.reels.length : next;
    if (page != shown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pages.hasClients) _pages.jumpToPage(page);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _playback.show(widget.reels, _index);
      _updateActive();
      _checkEnd();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _updateActive();
  }

  void _updateActive() => _playback.setActive(
    _foreground && _onScreen && !_atEnd && _signedIn && _call?.value != true,
  );

  void _showFirst() {
    if (_pages.hasClients) _pages.jumpToPage(0);
  }

  void _pageChanged(int index) {
    // Ignore the notification a list change causes before its jump.
    if (index > widget.reels.length) return;
    if (index == widget.reels.length) {
      if (!widget.hasMore) return;
      _index = index - 1;
      _atEnd = true;
      _updateActive();
      return _checkEnd();
    }
    _index = index;
    _atEnd = false;
    _playback.show(widget.reels, index);
    _updateActive();
    _checkEnd();
  }

  void _checkEnd() {
    if (_index >= widget.reels.length - 3) widget.onNearEnd?.call();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _preferences.removeListener(_updateActive);
    widget.toFirst?.removeListener(_showFirst);
    _call?.removeListener(_updateActive);
    _playback.dispose();
    _pages.dispose();
    unawaited(_mutations.close());
    if (_borrowedLikes == null) unawaited(_likes.close());
    if (_borrowedSaves == null) unawaited(_saves.close());
    super.dispose();
  }

  // ---------------- Actions ----------------

  void _error(String message) =>
      TravibeToast.show(context, TravibeToastData.error(message));

  Future<void> _like(PostModel reel, LikeValue shown) async {
    if (!_signedIn) return;
    final error = await _likes.toggle(
      LikeTarget.post(int.parse(reel.id)),
      initial: shown,
    );
    if (mounted && error != null) _error(error.message);
  }

  /// A double tap likes; it never takes a like back.
  void _likeOnly(PostModel reel, LikeValue shown) {
    final now = _likes.value(LikeTarget.post(int.parse(reel.id))) ?? shown;
    if (!now.isLiked && !now.pending) unawaited(_like(reel, now));
  }

  Future<void> _save(PostModel reel) async {
    if (!_signedIn) return;
    final error = await _saves.toggle(reel);
    if (mounted && error != null) _error(error.message);
  }

  /// One sheet at a time, whatever is tapped.
  Future<void> _once(Future<void> Function() open) async {
    if (_busy || !_signedIn) return;
    _busy = true;
    try {
      await open();
    } finally {
      _busy = false;
    }
  }

  Future<void> _comments(PostModel reel) => _once(
    () => CommentsScreen.open(
      context,
      repo: widget.comments,
      postId: int.parse(reel.id),
      initialCount: reel.commentsCount,
      commentsDisabled: reel.commentsDisabled,
      likes: _likes,
      parentId: widget.openComments ? widget.highlightParentId : null,
      highlightCommentId: widget.openComments
          ? widget.highlightCommentId
          : null,
      onCountChanged: (count) => _activity?.setCommentsCount(reel.id, count),
    ),
  );

  Future<void> _likedBy(PostModel reel, int count) => _once(
    () => LikedBySheet.show(
      context,
      postId: int.parse(reel.id),
      count: count,
      repo: widget.likers,
    ),
  );

  Future<void> _share(PostModel reel) =>
      _once(() => SendPostSheet.show(context, post: reel));

  Future<void> _options(PostModel reel) => _once(
    () => showReelOptions(
      context,
      reel: reel,
      playback: _playback,
      mutations: _mutations,
    ),
  );

  Widget _page(PostModel source) => BlocBuilder<LikesCubit, LikesState>(
    bloc: _likes,
    builder: (context, _) => BlocBuilder<SavesCubit, SavesState>(
      bloc: _saves,
      builder: (context, saves) {
        final activity = context.watch<PostActivityCubit?>()?.state;
        final like =
            _likes.value(LikeTarget.post(int.parse(source.id))) ??
            LikeValue(isLiked: source.isLiked, count: source.likesCount);
        final reel = source.copyWith(
          isSaved: saves.values[source.id],
          commentsCount: activity?.comments[source.id],
          commentsDisabled: activity?.commentsDisabled[source.id],
        );
        return ReelPage(
          reel: reel,
          playback: _playback,
          like: like,
          savePending: saves.pending.contains(reel.id),
          own: isOwnReel(context, reel),
          onLike: () => _like(reel, like),
          onDoubleTapLike: () => _likeOnly(reel, like),
          onLikesCount: () => _likedBy(reel, like.count),
          onComments: () => _comments(reel),
          onShare: () => _share(reel),
          onSave: () => _save(reel),
          onOptions: () => _options(reel),
        );
      },
    ),
  );

  static const _endKey = ValueKey('reel-end');

  Widget _endPage() => switch (widget.moreError) {
    final error? => ColoredBox(
      color: Colors.black,
      child: Center(
        child: ErrorRetryView(
          message: error,
          onRetry: () => widget.onRetryMore?.call(),
        ),
      ),
    ),
    null => const ReelSkeleton(),
  };

  @override
  Widget build(BuildContext context) {
    final pages = PageView.builder(
      key: const ValueKey('reel-pages'),
      controller: _pages,
      scrollDirection: Axis.vertical,
      physics: const AlwaysScrollableScrollPhysics(),
      onPageChanged: _pageChanged,
      itemCount: widget.reels.length + (widget.hasMore ? 1 : 0),
      findChildIndexCallback: (key) {
        if (key == _endKey) return widget.hasMore ? widget.reels.length : null;
        final index = widget.reels.indexWhere(
          (reel) => ValueKey('reel-${reel.id}') == key,
        );
        return index < 0 ? null : index;
      },
      itemBuilder: (context, index) => index == widget.reels.length
          ? KeyedSubtree(key: _endKey, child: _endPage())
          : KeyedSubtree(
              key: ValueKey('reel-${widget.reels[index].id}'),
              child: _page(widget.reels[index]),
            ),
    );
    final refresh = widget.onRefresh;
    return refresh == null
        ? pages
        : FloatingRefreshIndicator(
            onRefresh: refresh,
            refreshing: widget.refreshing,
            topOffset: MediaQuery.paddingOf(context).top + ReelTopBar.height,
            child: pages,
          );
  }
}
