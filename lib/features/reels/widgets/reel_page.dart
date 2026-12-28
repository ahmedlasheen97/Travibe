import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/media/app_image_cache.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/utils/formatters.dart';
import 'package:travibe/core/widgets/error_retry_view.dart';
import 'package:travibe/core/widgets/home_post_caption.dart';
import 'package:travibe/core/widgets/tap_target_region.dart';
import 'package:travibe/core/widgets/travibe_loading_indicator.dart';
import 'package:travibe/core/widgets/user_profile_link.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/follow/widgets/follow_action_builder.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/home/widgets/home_user_avatar.dart';
import 'package:travibe/features/likes/data/like_model.dart';
import 'package:travibe/features/reels/playback/reel_playback.dart';
import 'package:travibe/l10n/l10n.dart';
import 'package:video_player/video_player.dart';

/// Figma "Others Reels" / "My Reel": the video, its author and caption, and
/// the action rail. A tap pauses or resumes; a double tap likes.
class ReelPage extends StatelessWidget {
  const ReelPage({
    super.key,
    required this.reel,
    required this.playback,
    required this.like,
    required this.own,
    this.savePending = false,
    required this.onLike,
    required this.onDoubleTapLike,
    required this.onLikesCount,
    required this.onComments,
    required this.onShare,
    required this.onSave,
    required this.onOptions,
  });
  final PostModel reel;
  final ReelPlayback playback;
  final LikeValue like;
  final bool own, savePending;
  final VoidCallback onLike, onComments, onShare, onSave, onOptions;

  /// Only ever likes, never unlikes.
  final VoidCallback onDoubleTapLike;

  /// The like count: who liked it.
  final VoidCallback onLikesCount;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: playback,
    builder: (context, _) {
      final player = playback.playerOf(reel.id);
      final failed = player?.status == ReelPlayerStatus.failed;
      return Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          Semantics(
            button: true,
            label: playback.paused
                ? context.l10n.playVideo
                : context.l10n.pauseVideo,
            child: _VideoTaps(
              onTap: playback.togglePaused,
              onDoubleTap: onDoubleTapLike,
              child: ReelVideo(player: player, thumbnail: reelThumbnail(reel)),
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: IgnorePointer(child: _BottomShade()),
          ),
          if (failed)
            ErrorRetryView(
              message: context.l10n.reelCouldNotPlay,
              onRetry: () => playback.retry(reel.id),
            )
          else if (playback.paused)
            const Center(
              child: IgnorePointer(
                child: Icon(
                  Icons.play_arrow_rounded,
                  key: ValueKey('reel-paused'),
                  size: 72,
                  color: Colors.white70,
                ),
              ),
            ),
          PositionedDirectional(
            start: AppSizes.adaptiveWidth(20),
            end: AppSizes.adaptiveWidth(78),
            bottom: AppSizes.adaptiveHeight(24),
            child: _Details(reel: reel, own: own),
          ),
          PositionedDirectional(
            end: AppSizes.adaptiveWidth(14),
            bottom: AppSizes.adaptiveHeight(16),
            child: _Rail(page: this),
          ),
        ],
      );
    },
  );
}

/// Tap and double tap on the video, with the heart a double tap shows.
class _VideoTaps extends StatefulWidget {
  const _VideoTaps({
    required this.onTap,
    required this.onDoubleTap,
    required this.child,
  });
  final VoidCallback onTap, onDoubleTap;
  final Widget child;

  @override
  State<_VideoTaps> createState() => _VideoTapsState();
}

class _VideoTapsState extends State<_VideoTaps>
    with SingleTickerProviderStateMixin {
  late final _heart = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: .3,
        end: 1.15,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 20,
    ),
    TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 12),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 68),
  ]).animate(_heart);
  late final _opacity = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 10),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 60),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
  ]).animate(_heart);

  @override
  void dispose() {
    _heart.dispose();
    super.dispose();
  }

  void _tap() {
    // The third of a few quick taps is another like, not a pause. A single tap
    // is reported kDoubleTapTimeout after it happened.
    final since = _heart.isAnimating ? _heart.lastElapsedDuration : null;
    if (since != null && since < kDoubleTapTimeout * 2) return _like();
    widget.onTap();
  }

  void _like() {
    unawaited(_heart.forward(from: 0));
    widget.onDoubleTap();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      GestureDetector(
        key: const ValueKey('reel-video'),
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        onDoubleTap: _like,
        child: widget.child,
      ),
      IgnorePointer(
        child: Center(
          child: AnimatedBuilder(
            animation: _heart,
            builder: (context, heart) => _heart.isAnimating
                ? Opacity(
                    opacity: _opacity.value,
                    child: Transform.scale(scale: _scale.value, child: heart),
                  )
                : const SizedBox.shrink(),
            child: SvgPicture.asset(
              'assets/images/interactions/heart.svg',
              key: const ValueKey('reel-heart'),
              width: 110,
              height: 110,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    ],
  );
}

/// The poster frame; never the playlist itself.
String? reelThumbnail(PostModel reel) {
  final url = reel.media.isEmpty ? null : reel.media.first.thumbnailUrl;
  return url == null || url.isEmpty ? null : url;
}

/// Portrait videos fill the page; wide ones are shown whole.
class ReelVideo extends StatelessWidget {
  const ReelVideo({super.key, required this.player, this.thumbnail});
  final ReelPlayer? player;
  final String? thumbnail;

  @override
  Widget build(BuildContext context) {
    final controller = player?.controller;
    if (controller == null || player!.status != ReelPlayerStatus.ready) {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (thumbnail case final url?)
            Image(
              image: appNetworkImage(url),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          if (player?.status != ReelPlayerStatus.failed)
            const Center(child: TravibeLoadingIndicator(size: 40)),
        ],
      );
    }
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, video) => Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: value.aspectRatio < .8 ? BoxFit.cover : BoxFit.contain,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: value.size.width > 0 ? value.size.width : 9,
              height: value.size.height > 0 ? value.size.height : 16,
              child: video,
            ),
          ),
          if (value.isBuffering && value.isPlaying)
            const Center(child: TravibeLoadingIndicator(size: 40)),
        ],
      ),
      child: VideoPlayer(controller),
    );
  }
}

class _BottomShade extends StatelessWidget {
  const _BottomShade();

  @override
  Widget build(BuildContext context) => Container(
    height: AppSizes.adaptiveHeight(230),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Color(0xCC000000)],
      ),
    ),
  );
}

const _shadows = [
  Shadow(offset: Offset(0, 2), blurRadius: 4, color: Color(0x52000000)),
];

class _Rail extends StatefulWidget {
  const _Rail({required this.page});
  final ReelPage page;

  @override
  State<_Rail> createState() => _RailState();
}

class _RailState extends State<_Rail> {
  final _likesCountKey = GlobalKey();

  /// Down into the empty space above the comments icon.
  static Rect _likesCountArea(Rect count) => Rect.fromLTWH(
    count.left,
    count.top,
    math.max(minTapTarget, count.width),
    math.max(minTapTarget, count.height),
  );

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    final l10n = context.l10n;
    final reel = page.reel;
    final rail = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RailButton(
          countKey: _likesCountKey,
          buttonKey: const ValueKey('reel-like'),
          icon: page.like.isLiked
              ? 'interactions/heart.svg'
              : 'interactions/heart2.svg',
          tinted: !page.like.isLiked,
          label: page.like.isLiked ? l10n.unlikePost : l10n.likePost,
          toggled: page.like.isLiked,
          count: page.like.count,
          onTap: page.like.pending ? null : page.onLike,
          onCountTap: page.onLikesCount,
        ),
        _RailButton(
          key: const ValueKey('reel-comments'),
          icon: 'interactions/message.svg',
          label: l10n.comments,
          count: reel.commentsCount,
          onTap: page.onComments,
        ),
        _RailButton(
          key: const ValueKey('reel-share'),
          icon: 'icons/send.svg',
          label: l10n.sharePost,
          onTap: page.onShare,
        ),
        _RailButton(
          key: const ValueKey('reel-save'),
          icon: reel.isSaved
              ? 'interactions/archive 2.svg'
              : 'interactions/archive.svg',
          label: reel.isSaved ? l10n.unsavePost : l10n.savePost,
          toggled: reel.isSaved,
          onTap: page.savePending ? null : page.onSave,
        ),
        _RailButton(
          key: const ValueKey('reel-more'),
          label: l10n.reelOptions,
          onTap: page.onOptions,
        ),
      ],
    );
    return TapTargetRegion(
      target: _likesCountKey,
      area: _likesCountArea,
      child: rail,
    );
  }
}

/// 24px icon in a 48px-wide tap area, with an optional count below. The count
/// belongs to the button unless [onCountTap] gives it its own action.
class _RailButton extends StatelessWidget {
  const _RailButton({
    super.key,
    this.buttonKey,
    this.countKey,
    this.icon,
    this.tinted = true,
    required this.label,
    this.toggled,
    this.count,
    required this.onTap,
    this.onCountTap,
  });

  /// Key of the button without a count that has its own action.
  final Key? buttonKey;

  /// Key of the count's tap area, with [onCountTap].
  final Key? countKey;

  /// Under `assets/images/`; null draws ⋮.
  final String? icon;
  final bool tinted;
  final String label;
  final bool? toggled;
  final int? count;
  final VoidCallback? onTap, onCountTap;

  @override
  Widget build(BuildContext context) {
    final space = AppSizes.adaptiveHeight(8);
    final onCountTap = this.onCountTap;
    if (onCountTap == null || count == null) {
      return _button(EdgeInsets.symmetric(vertical: space), [
        _icon,
        if (count != null) _count,
      ]);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button(EdgeInsets.only(top: space), [_icon]),
        Semantics(
          button: true,
          label: context.l10n.viewLikes,
          value: formatCount(count!),
          child: InkResponse(
            key: const ValueKey('reel-likes-count'),
            onTap: onCountTap,
            radius: 28,
            child: SizedBox(
              key: countKey,
              width: 48,
              child: Padding(
                padding: EdgeInsets.only(bottom: space),
                child: ExcludeSemantics(child: _count),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _button(EdgeInsets padding, List<Widget> children) => Semantics(
    key: buttonKey,
    button: true,
    enabled: onTap != null,
    toggled: toggled,
    label: label,
    child: InkResponse(
      onTap: onTap,
      radius: 28,
      child: SizedBox(
        width: 48,
        child: Padding(
          padding: padding,
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    ),
  );

  Widget get _icon => switch (icon) {
    final icon? => SvgPicture.asset(
      'assets/images/$icon',
      width: 24,
      height: 24,
      colorFilter: tinted
          ? const ColorFilter.mode(Colors.white, BlendMode.srcIn)
          : null,
    ),
    null => const Icon(Icons.more_vert, color: Colors.white, shadows: _shadows),
  };

  Widget get _count => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        formatCount(count!),
        style: TextStyle(
          color: Colors.white,
          fontSize: AppSizes.adaptiveFont(14),
          fontWeight: FontWeight.w500,
          height: 24 / 14,
          shadows: _shadows,
        ),
      ),
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.reel, required this.own});
  final PostModel reel;
  final bool own;

  @override
  Widget build(BuildContext context) {
    final caption = reel.content?.trim() ?? '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: UserProfileLink(
                userId: reel.user.id,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HomeUserAvatar(url: reel.user.avatarUrl, size: 40),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reel.user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: AppSizes.adaptiveFont(16),
                              fontWeight: FontWeight.w600,
                              height: 1.5,
                              shadows: _shadows,
                            ),
                          ),
                          Text(
                            timeAgo(reel.createdAt),
                            maxLines: 1,
                            style: TextStyle(
                              color: const Color(0xFFBDBCBB),
                              fontSize: AppSizes.adaptiveFont(12),
                              height: 16 / 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!own && context.read<FollowCubit?>() != null) ...[
              const SizedBox(width: 16),
              _FollowPill(author: reel.user),
            ],
          ],
        ),
        if (caption.isNotEmpty) ...[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .35,
            ),
            child: SingleChildScrollView(
              primary: false,
              physics: const ClampingScrollPhysics(),
              child: HomePostCaption(
                postId: reel.id,
                text: caption,
                collapsedLines: 1,
                moreLabel: context.l10n.captionMore,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppSizes.adaptiveFont(16),
                  height: 1.5,
                  shadows: _shadows,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Shown until the viewer follows the author; Unfollow is in the ⋮ menu.
class _FollowPill extends StatelessWidget {
  const _FollowPill({required this.author});
  final PostAuthorModel author;

  @override
  Widget build(BuildContext context) => FollowActionBuilder(
    userId: author.id,
    initialFollowing: author.isFollowing,
    initialRequested: author.followRequested,
    isPrivate: author.isPrivate,
    builder: (context, relation, pending, toggle) => relation.isFollowing
        ? const SizedBox.shrink()
        : Semantics(
            button: true,
            child: Material(
              color: const Color(0xFF2F2E2D),
              borderRadius: BorderRadius.circular(32),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey('reel-follow'),
                onTap: author.isBlocked ? null : toggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(
                    relation.isRequested
                        ? context.l10n.followStateRequested
                        : context.l10n.followAction,
                    style: TextStyle(
                      color: DarkColors.whiteColor,
                      fontSize: AppSizes.adaptiveFont(16),
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
  );
}
