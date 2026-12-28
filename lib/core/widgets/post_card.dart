import 'dart:math' as math;

import 'package:travibe/core/theme/app_font.dart';
import 'package:travibe/core/widgets/user_profile_link.dart';
import 'package:travibe/core/utils/viewer_identity.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:travibe/core/widgets/home_post_caption.dart';
import 'package:travibe/core/widgets/directional_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/utils/formatters.dart';
import 'package:travibe/features/home/cubit/post_activity_cubit.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/more_options_button.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/action_icon_button.dart';
import 'package:travibe/core/widgets/display_sized_image.dart';
import 'package:travibe/core/widgets/image_retry_signal.dart';
import 'package:travibe/core/widgets/tap_target_region.dart';
import 'package:travibe/core/media/app_image_cache.dart';
import 'package:travibe/features/home/widgets/post_image_viewer.dart';
import 'package:travibe/l10n/l10n.dart';

class PostCard extends StatefulWidget {
  final bool responsive;
  final bool homePresentation;

  /// Post screen (Figma): no card surface, full caption, "N Likes", bare icons.
  final bool detailPresentation;
  final Object? authorId;
  // Optional identity from an already-confirmed /user read in the same session.
  final Object? currentUserId;
  final int? currentUserSessionRevision;
  final String? postId;
  final bool isSaved;
  final bool isSavePending;
  final VoidCallback? onSaveTap;
  final String name;
  final VoidCallback? onMoreTap;

  /// False when the host shows the ⋮ menu elsewhere (Post screen app bar).
  final bool showMoreButton;
  final VoidCallback? onCommentsTap;
  final VoidCallback? onLikeTap;

  /// Like count tap (opens "Liked by"); never toggles the like.
  final VoidCallback? onLikesCountTap;

  /// Taps on text or empty space; buttons and images keep their own actions.
  final VoidCallback? onOpen;

  /// Image tap at [index]; null opens the full-screen [PostImageViewer].
  final void Function(int index)? onImageTap;
  final bool isLiked;
  final bool isLikePending;
  final VoidCallback? onShareTap;

  final String? avatar;
  final String time;
  final String text;
  final String? location;
  final String? image; // single image
  final List<String>? images; // carousel

  /// Per item of [image]/[images], in order: the video's URL when that item
  /// is a video (the image is then its thumbnail), otherwise null.
  final List<String?>? videoUrls;

  /// Per item of [image]/[images], in order: its width / height, or null when
  /// unknown (then read from the loaded image).
  final List<double?>? imageRatios;

  /// Images keep their shape between these two and are cropped outside them.
  static const minImageRatio = 4 / 5, maxImageRatio = 16 / 9;
  final String likes;
  final String comments;
  final bool showFollowButton;
  final bool neutralFollowButton;
  final bool isFollowing;

  /// A pending follow request (private account): grey "Requested".
  final bool isFollowRequested;
  final bool isFollowPending;
  final VoidCallback? onFollowTap;

  /// Author picture diameter; null keeps the default 40 (scaled when
  /// [responsive]).
  final double? avatarSize;

  const PostCard({
    super.key,
    required this.name,
    this.postId,
    this.responsive = false,
    this.homePresentation = false,
    this.detailPresentation = false,
    this.authorId,
    this.currentUserId,
    this.currentUserSessionRevision,
    this.isSaved = false,
    this.isSavePending = false,
    this.onSaveTap,
    required this.avatar,
    required this.time,
    required this.text,
    this.location,
    this.image,
    this.images,
    this.videoUrls,
    this.imageRatios,
    required this.likes,
    required this.comments,
    this.showFollowButton = false,
    this.neutralFollowButton = false,
    this.isFollowing = false,
    this.isFollowRequested = false,
    this.isFollowPending = false,
    this.onFollowTap,
    this.onMoreTap,
    this.showMoreButton = true,
    this.avatarSize,
    this.onCommentsTap,
    this.onLikeTap,
    this.onLikesCountTap,
    this.onOpen,
    this.onImageTap,
    this.isLiked = false,
    this.isLikePending = false,
    this.onShareTap,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  int _imageIndex = 0;
  final _likesCountKey = GlobalKey();

  /// Keeps a tap on [control] inside it, even while it is disabled (null
  /// handler, pending), so it never falls through to [PostCard.onOpen].
  /// An enabled control is deeper in the hit test, so it still wins.
  Widget _ownTap(Widget control) => widget.onOpen == null
      ? control
      : GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () {},
          child: control,
        );

  double _w(double value) =>
      widget.responsive ? AppSizes.adaptiveWidth(value) : value;
  double _h(double value) =>
      widget.responsive ? AppSizes.adaptiveHeight(value) : value;
  double _r(double value) =>
      widget.responsive ? AppSizes.adaptiveRadius(value) : value;
  double _font(double value) =>
      widget.responsive ? AppSizes.adaptiveFont(value) : value;

  bool get _hasCarousel => widget.images != null && widget.images!.length > 1;
  bool get _hasSingleImage => widget.images == null && widget.image != null;

  List<String> get _imageUrls =>
      widget.images ?? [if (widget.image != null) widget.image!];

  /// Unique to this card, so the same post shown twice (e.g. Home and
  /// Profile tabs both mounted) never has two heroes with one tag.
  Object _heroTag(int index) => (_PostMediaHero, this, index);

  void _openImage(int index) {
    final onImageTap = widget.onImageTap;
    if (onImageTap != null) return onImageTap(index);
    final urls = _imageUrls;
    if (!urls.any((url) => url.startsWith('https://'))) return;
    PostImageViewer.open(
      context,
      urls: urls,
      index: index,
      heroTags: [for (var i = 0; i < urls.length; i++) _heroTag(i)],
      videoUrls: widget.videoUrls,
    );
  }

  bool _isVideo(int index) {
    final videos = widget.videoUrls;
    return videos != null && index < videos.length && videos[index] != null;
  }

  /// [child] (image [index]) as a Hero that opens the viewer on tap; the
  /// tap stays here instead of opening the post. A video's thumbnail gets a
  /// light scrim and a centred play icon (outside the Hero, so only the
  /// image flies).
  Widget _tappableImage(int index, Widget child) {
    final video = _isVideo(index);
    Widget content = Hero(tag: _heroTag(index), child: child);
    if (video) {
      content = Stack(
        alignment: Alignment.center,
        children: [
          content,
          const Positioned.fill(
            child: IgnorePointer(child: ColoredBox(color: Color(0x40000000))),
          ),
          IgnorePointer(
            child: SvgPicture.asset(
              'assets/images/home/video-play.svg',
              key: ValueKey('post-video-play-$index'),
              width: _r(44),
              height: _r(44),
            ),
          ),
        ],
      );
    }
    return Semantics(
      button: true,
      label: context.l10n.mediaPosition(
        video ? context.l10n.playVideo : context.l10n.viewImage,
        index + 1,
        _imageUrls.length,
      ),
      child: GestureDetector(
        key: ValueKey('post-image-$index'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _openImage(index),
        child: content,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.detailPresentation;
    Widget card = Container(
      padding: detail ? EdgeInsets.zero : EdgeInsets.all(_w(16)),
      decoration: detail
          ? null
          : BoxDecoration(
              color: const Color(0xFF141414),
              borderRadius: BorderRadius.circular(_r(20)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KeyedSubtree(
            key: const ValueKey('post-header'),
            child: _buildHeader(),
          ),
          if (widget.text.isNotEmpty) ...[
            SizedBox(height: _h(widget.homePresentation ? 20 : 12)),
            _buildText(),
          ],
          if (widget.location != null) ...[
            SizedBox(height: _h(10)),
            _buildLocation(),
          ],
          if (_hasCarousel) ...[
            SizedBox(height: _h(12)),
            _buildCarousel(),
          ] else if (_hasSingleImage) ...[
            SizedBox(height: _h(12)),
            _buildSingleImage(),
          ],
          SizedBox(
            key: const ValueKey('post-content-actions-gap'),
            height: widget.homePresentation ? 20 : _h(12),
          ),
          KeyedSubtree(
            key: const ValueKey('post-actions'),
            child: _buildActions(),
          ),
        ],
      ),
    );
    if (widget.onLikesCountTap != null) {
      card = TapTargetRegion(
        target: _likesCountKey,
        area: _likesCountArea,
        child: card,
      );
    }
    final onOpen = widget.onOpen;
    if (onOpen == null) return card;
    // Buttons inside win the gesture arena; everything else opens the post.
    return Semantics(
      onTapHint: context.l10n.openPost,
      child: GestureDetector(
        key: const ValueKey('post-open'),
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: card,
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        _ownTap(
          UserProfileLink(userId: widget.authorId, child: _buildAvatar()),
        ),
        SizedBox(width: _w(10)),
        // Only the text is a profile link; the rest of the row opens the post.
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _ownTap(
              UserProfileLink(
                userId: widget.authorId,
                child: Column(
                  key: const ValueKey('post-author-text'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.name,
                      maxLines: widget.responsive ? 2 : null,
                      overflow: widget.responsive
                          ? TextOverflow.ellipsis
                          : null,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: _font(14),
                      ),
                    ),
                    Text(
                      widget.time,
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: _font(12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (widget.showFollowButton) _authorFollowAction(),
        if (widget.showMoreButton)
          _ownTap(
            MoreOptionsButton(
              key: const ValueKey('post-more'),
              onTap: widget.onMoreTap,
              size: widget.responsive ? _r(38) : AppSizes.w38,
              height: widget.responsive ? _r(38) : AppSizes.h38,
              radius: _r(20),
            ),
          ),
      ],
    );
  }

  Widget _buildAvatar() {
    final current = context.read<CurrentUserCubit?>();
    if (widget.authorId == null || current == null) {
      return _avatarImage(widget.avatar);
    }
    // My own posts follow my current picture, so a new upload shows here
    // without reloading the feed.
    return BlocBuilder<CurrentUserCubit, CurrentUserState>(
      bloc: current,
      buildWhen: (a, b) => a.profile?.avatarUrl != b.profile?.avatarUrl,
      builder: (context, state) {
        final mine = state.profile?.avatarUrl;
        final own =
            mine != null &&
            mine.isNotEmpty &&
            normalizeUserId(widget.authorId) ==
                normalizeUserId(state.profile?.id);
        return _avatarImage(own ? mine : widget.avatar);
      },
    );
  }

  Widget _avatarImage(String? avatar) {
    final radius = widget.avatarSize == null ? _r(20) : widget.avatarSize! / 2;
    if (avatar == null || avatar.isEmpty) {
      return CircleAvatar(
        key: const ValueKey('post-author-avatar'),
        radius: radius,
        backgroundColor: Color(0xFF2A2A2A),
        child: Icon(Icons.person_rounded, color: Colors.white54),
      );
    }
    // The person placeholder shows while the picture loads or if it fails,
    // instead of a bare (theme-black) circle.
    return CircleAvatar(
      key: const ValueKey('post-author-avatar'),
      radius: radius,
      // The picture is decoded at its drawn size.
      backgroundColor: const Color(0xFF2A2A2A),
      foregroundImage: DisplaySizedImage.of(
        context,
        _imageProvider(avatar),
        logicalWidth: radius * 2,
        logicalHeight: radius * 2,
      ),
      onForegroundImageError: (_, _) {},
      child: const Icon(Icons.person_rounded, color: Colors.white54),
    );
  }

  String? _currentUserId() => viewerUserId(
    context,
    fallbackId: widget.currentUserId,
    fallbackSession: widget.currentUserSessionRevision,
  );

  bool _canDisplayFollow() {
    // Keep the existing API for static/legacy cards without author metadata.
    // Every model-backed follow-enabled card supplies the real author ID.
    if (widget.authorId == null) return true;
    final author = normalizeUserId(widget.authorId);
    final viewer = _currentUserId();
    // Unknown identity is not ownership proof, and must not flash a follow CTA.
    return author != null && viewer != null && author != viewer;
  }

  Widget _authorFollowAction() {
    Widget action() => _canDisplayFollow()
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ownTap(_buildFollowButton()),
              SizedBox(width: _w(8)),
            ],
          )
        : const SizedBox.shrink();
    if (widget.authorId == null) return action();
    final current = context.read<CurrentUserCubit?>();
    return ListenableBuilder(
      listenable: PreferencesManager(),
      builder: (context, _) => current == null
          ? action()
          : BlocBuilder<CurrentUserCubit, CurrentUserState>(
              bloc: current,
              builder: (context, state) => action(),
            ),
    );
  }

  Widget _buildFollowButton() {
    // "Requested" shares the outlined Following look with a grey label.
    final followed = widget.isFollowing || widget.isFollowRequested;
    return InkWell(
      onTap: widget.isFollowPending || widget.onFollowTap == null
          ? null
          : () {
              // A retained tap handler can predate an identity/session update.
              if (mounted && _canDisplayFollow()) widget.onFollowTap!();
            },
      overlayColor: widget.neutralFollowButton
          ? const WidgetStatePropertyAll(Colors.white10)
          : null,
      borderRadius: BorderRadius.circular(
        _r(widget.neutralFollowButton ? 30 : 20),
      ),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: _w(14), vertical: _h(8)),
        decoration: BoxDecoration(
          color: widget.neutralFollowButton
              ? (followed ? const Color(0xFF262626) : const Color(0xFF303030))
              : (followed ? Colors.transparent : DarkColors.primaryColor),
          border: followed
              ? Border.all(
                  color: widget.neutralFollowButton
                      ? const Color(0xFF444444)
                      : const Color(0xFF3B3B3B),
                )
              : null,
          borderRadius: BorderRadius.circular(
            _r(widget.neutralFollowButton ? 30 : 20),
          ),
        ),
        // Paint Follow's new border without adding inset/size. Following already
        // had a decoration border, so its original layout is retained above.
        foregroundDecoration: widget.neutralFollowButton && !followed
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(_r(30)),
                border: Border.all(color: const Color(0xFF444444)),
              )
            : null,
        child: Text(
          widget.isFollowPending
              ? context.l10n.commonUpdating
              : widget.isFollowing
              ? context.l10n.followStateFollowing
              : widget.isFollowRequested
              ? context.l10n.followStateRequested
              : context.l10n.followAction,
          style: TextStyle(
            color: !widget.isFollowPending && widget.isFollowRequested
                ? const Color(0xFF989693)
                : Colors.white,
            fontSize: _font(12),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildText() {
    if (widget.detailPresentation) {
      return DirectionalText(
        widget.text,
        style: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontFamilyFallback: appFontFallback,
          color: Colors.white,
          fontSize: _font(16),
          height: 1.5,
        ),
      );
    }
    if (widget.homePresentation) {
      return HomePostCaption(
        key: ValueKey(widget.postId),
        postId: widget.postId,
        text: widget.text,
        style: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontFamilyFallback: appFontFallback,
          color: Colors.white,
          fontSize: _font(14),
          height: 1.4,
        ),
      );
    }
    // Same caption as Home, collapsed to three lines.
    return HomePostCaption(
      key: ValueKey(widget.postId),
      postId: widget.postId,
      collapsedLines: 3,
      text: widget.text,
      style: TextStyle(color: Colors.white, fontSize: _font(14), height: 1.4),
    );
  }

  Widget _buildLocation() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: _w(10), vertical: _h(6)),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(_r(20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.location_on_outlined,
            color: Colors.white70,
            size: 14,
          ),
          SizedBox(width: _w(4)),
          if (widget.responsive)
            Flexible(
              child: Text(
                widget.location!,
                style: TextStyle(
                  color: DarkColors.whiteColor,
                  fontSize: _font(12),
                ),
              ),
            )
          else
            Text(
              widget.location!,
              style: TextStyle(
                color: DarkColors.whiteColor,
                fontSize: _font(12),
              ),
            ),
        ],
      ),
    );
  }

  /// [path] decoded at the size it is drawn: [width] (from the layout) ×
  /// [height] logical pixels, covered.
  ImageProvider _sized(String path, double width, double height) =>
      DisplaySizedImage.of(
        context,
        _imageProvider(path),
        logicalWidth: width,
        logicalHeight: height,
      );

  /// Shapes read from loaded images whose size the server did not send, so a
  /// card has the right height the next time it is built.
  static final _readRatios = <String, double>{};

  double? _ratioOf(int index) {
    final ratios = widget.imageRatios;
    return (ratios != null && index < ratios.length ? ratios[index] : null) ??
        _readRatios[_imageUrls[index]];
  }

  static double _shown(double ratio) =>
      ratio.clamp(PostCard.minImageRatio, PostCard.maxImageRatio);

  /// The height of the image area; [fallback] until the shape is known. The
  /// first image decides for a whole carousel, so swiping never moves the card.
  double _imageHeight(double width, double fallback) {
    final ratio = _ratioOf(0);
    return ratio == null || !width.isFinite ? fallback : width / _shown(ratio);
  }

  Widget _image(int index, double width, double height) {
    final url = _imageUrls[index];
    final ratio = _ratioOf(index);
    // Another shape than its carousel: whole, not cropped to the first one's.
    final whole =
        index > 0 &&
        ratio != null &&
        (_shown(ratio) * height / width - 1).abs() > .02;
    return _tappableImage(
      index,
      RetryingPostImage(
        image: _sized(url, width, height),
        height: height,
        width: double.infinity,
        fit: whole ? BoxFit.contain : BoxFit.cover,
        onRatio: ratio != null
            ? null
            : (value) {
                if (_readRatios.length >= 500) {
                  _readRatios.remove(_readRatios.keys.first);
                }
                _readRatios[url] = value;
                if (mounted) setState(() {});
              },
        errorBuilder: (_) => _imageError(height),
      ),
    );
  }

  Widget _buildSingleImage() => ClipRRect(
    borderRadius: BorderRadius.circular(_r(16)),
    // Decoded at display size (perf) and retried on reconnect (main).
    child: LayoutBuilder(
      builder: (context, constraints) => _image(
        0,
        constraints.maxWidth,
        _imageHeight(constraints.maxWidth, _h(220)),
      ),
    ),
  );

  Widget _buildCarousel() => ClipRRect(
    borderRadius: BorderRadius.circular(_r(16)),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = _imageHeight(width, _h(260));
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              PageView.builder(
                itemCount: widget.images!.length,
                onPageChanged: (i) => setState(() => _imageIndex = i),
                itemBuilder: (context, i) => _image(i, width, height),
              ),
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    widget.images!.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _imageIndex ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _imageIndex ? Colors.white : Colors.white38,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _imageError(double height) {
    return Container(
      height: height,
      width: double.infinity,
      color: const Color(0xFF1C1C1C),
      child: const Icon(Icons.broken_image_outlined, color: Colors.white38),
    );
  }

  Widget _buildActions() {
    // Only this post's comment count: other posts' changes don't rebuild it.
    final count = context.select<PostActivityCubit?, int?>(
      (activity) => activity?.state.comments[widget.postId],
    );
    final bordered = !widget.detailPresentation;
    final actions = <Widget>[
      _ownTap(_buildLikeAction()),
      _ownTap(
        ActionIconButton(
          key: const ValueKey('post-comments'),
          responsive: widget.responsive,
          bordered: bordered,
          iconPath: 'assets/images/interactions/message.svg',
          count: count == null ? widget.comments : formatCount(count),
          onTap: widget.onCommentsTap,
        ),
      ),
      _ownTap(
        Semantics(
          button: true,
          label: context.l10n.sharePost,
          enabled: widget.onShareTap != null,
          child: ActionIconButton(
            key: const ValueKey('post-share'),
            responsive: widget.responsive,
            bordered: bordered,
            iconPath: 'assets/images/icons/send.svg',
            onTap: widget.onShareTap,
          ),
        ),
      ),
    ];
    final save = _ownTap(
      Semantics(
        button: true,
        toggled: widget.isSaved,
        label: widget.isSaved ? context.l10n.unsavePost : context.l10n.savePost,
        enabled: !widget.isSavePending && widget.onSaveTap != null,
        child: Tooltip(
          message: widget.isSaved
              ? context.l10n.unsavePost
              : context.l10n.savePost,
          child: ActionIconButton(
            key: const ValueKey('post-save'),
            responsive: widget.responsive,
            bordered: bordered,
            iconPath: widget.isSaved
                ? 'assets/images/interactions/archive 2.svg'
                : 'assets/images/interactions/archive.svg',
            onTap: widget.isSavePending ? null : widget.onSaveTap,
          ),
        ),
      ),
    );
    if (widget.responsive) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              spacing: _w(8),
              runSpacing: _h(8),
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ),
          SizedBox(width: _w(8)),
          save,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        actions[0],
        SizedBox(width: AppSizes.w8),
        actions[1],
        SizedBox(width: AppSizes.w8),
        actions[2],
        const Spacer(),
        save,
      ],
    );
  }
}

/// Like control split in two inside one pill the size of [ActionIconButton]:
/// heart toggles the like, count opens "Liked by".
extension on _PostCardState {
  /// ActionIconButton's icon-to-count gap, shared by the two tap areas.
  double get _halfLikeGap =>
      (widget.responsive ? AppSizes.adaptiveWidth(6) : 6) / 2;

  /// At least [minTapTarget] square: first the empty gap after the heart, then
  /// the space towards the comments button.
  Rect _likesCountArea(Rect count) {
    final missing = math.max(0.0, minTapTarget - count.width);
    final heartSide = math.min(missing, _halfLikeGap);
    final otherSide = missing - heartSide;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final height = math.max(minTapTarget, count.height);
    return Rect.fromLTRB(
      count.left - (rtl ? otherSide : heartSide),
      count.center.dy - height / 2,
      count.right + (rtl ? heartSide : otherSide),
      count.center.dy + height / 2,
    );
  }

  Widget _buildLikeAction() {
    final responsive = widget.responsive;
    final radius = BorderRadius.circular(
      responsive ? AppSizes.adaptiveRadius(24) : AppSizes.r24,
    );
    final iconSize = responsive ? AppSizes.adaptiveRadius(18) : 18.0;
    final horizontal = responsive ? AppSizes.adaptiveWidth(8) : AppSizes.pw8;
    final vertical = responsive ? AppSizes.adaptiveHeight(6) : AppSizes.ph6;
    final halfGap = _halfLikeGap;
    final heart = Semantics(
      button: true,
      label: widget.isLiked ? context.l10n.unlikePost : context.l10n.likePost,
      toggled: widget.isLiked,
      enabled: !widget.isLikePending && widget.onLikeTap != null,
      child: InkWell(
        key: const ValueKey('post-like'),
        borderRadius: radius,
        onTap: widget.isLikePending ? null : widget.onLikeTap,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            horizontal,
            vertical,
            halfGap,
            vertical,
          ),
          child: SvgPicture.asset(
            widget.isLiked
                ? 'assets/images/interactions/heart.svg'
                : 'assets/images/interactions/heart2.svg',
            width: iconSize,
            height: iconSize,
          ),
        ),
      ),
    );
    final count = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        halfGap,
        vertical,
        horizontal,
        vertical,
      ),
      child: Text(
        widget.detailPresentation
            ? countLabel(widget.likes, context.l10n.likesCount)
            : widget.likes,
        style: TextStyle(
          color: DarkColors.whiteColor,
          fontSize: responsive ? AppSizes.adaptiveFont(13) : 13,
          height: ActionIconButton.countLineHeight,
        ),
      ),
    );
    return Container(
      key: const ValueKey('post-like-pill'),
      decoration: BoxDecoration(
        border: widget.detailPresentation
            ? null
            : Border.all(color: const Color(0xFF2E2E2E)),
        borderRadius: radius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          heart,
          if (widget.onLikesCountTap == null)
            count
          else
            Semantics(
              button: true,
              label: context.l10n.viewLikes,
              child: InkWell(
                key: const ValueKey('post-likes-count'),
                borderRadius: radius,
                onTap: widget.onLikesCountTap,
                child: ExcludeSemantics(key: _likesCountKey, child: count),
              ),
            ),
        ],
      ),
    );
  }
}

/// Namespace for post card image hero tags.
abstract final class _PostMediaHero {}

/// Network URL (from the API) or local asset path.
ImageProvider _imageProvider(String path) {
  if (path.startsWith('http')) return appNetworkImage(path);
  return AssetImage(path);
}

/// A post image that keeps the dark placeholder on failure and
/// re-requests when [ImageRetrySignal] fires (reconnect / Refresh).
class RetryingPostImage extends StatefulWidget {
  const RetryingPostImage({
    super.key,
    required this.image,
    required this.errorBuilder,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.onRatio,
    this.signal,
  });
  final ImageProvider image;
  final BoxFit fit;

  /// Called after the frame in which the image's width / height is known.
  final ValueChanged<double>? onRatio;
  final WidgetBuilder errorBuilder;
  final double? height, width;
  final ImageRetrySignal? signal;

  @override
  State<RetryingPostImage> createState() => _RetryingPostImageState();
}

class _RetryingPostImageState extends State<RetryingPostImage> {
  /// Failed loads after which automatic (reconnect) retries stop for this
  /// image; a manual Refresh/pull-to-refresh still retries and resets it.
  static const maxAutoAttempts = 5;

  late final ImageRetrySignal _signal =
      widget.signal ?? ImageRetrySignal.instance;
  bool _failed = false;
  int _attempt = 0, _failures = 0, _countedAttempt = -1;

  bool get _capped => _failures >= maxAutoAttempts;

  ImageStream? _stream;
  late final _sizeListener = ImageStreamListener((info, _) {
    final ratio = info.image.width / info.image.height;
    info.dispose();
    _stopReadingSize();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onRatio?.call(ratio);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }, onError: (_, _) {});

  void _readSize() {
    _stopReadingSize();
    if (widget.onRatio == null) return;
    _stream = widget.image.resolve(createLocalImageConfiguration(context));
    _stream!.addListener(_sizeListener);
  }

  void _stopReadingSize() {
    _stream?.removeListener(_sizeListener);
    _stream = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _readSize();
  }

  @override
  void initState() {
    super.initState();
    _signal.addListener(_retry);
  }

  @override
  void didUpdateWidget(RetryingPostImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) {
      _failed = false;
      _failures = 0;
      _signal.reportResolved(this);
      _readSize();
    }
  }

  Future<void> _retry() async {
    if (!_failed) return;
    if (_signal.lastBumpManual) {
      _failures = 0;
    } else if (_capped) {
      return;
    }
    _failed = false;
    await widget.image.evict();
    if (!mounted) return;
    setState(() => _attempt++);
    _readSize();
  }

  @override
  void dispose() {
    _stopReadingSize();
    _signal.removeListener(_retry);
    _signal.reportResolved(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Image(
    key: ValueKey(_attempt),
    image: widget.image,
    height: widget.height,
    width: widget.width,
    fit: widget.fit,
    frameBuilder: (context, child, frame, _) {
      if (frame != null) {
        _failures = 0;
        _signal.reportResolved(this);
      }
      return child;
    },
    errorBuilder: (context, _, _) {
      _failed = true;
      if (_countedAttempt != _attempt) {
        _countedAttempt = _attempt;
        _failures++;
      }
      // Lets Home watch for the connection to return (no toast needed);
      // once capped, this image no longer keeps the monitor running.
      if (_capped) {
        _signal.reportResolved(this);
      } else {
        _signal.reportFailed(this);
      }
      return widget.errorBuilder(context);
    },
  );
}
