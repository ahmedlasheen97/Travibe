import 'package:travibe/core/theme/app_font.dart';
import 'package:travibe/core/widgets/swipe_down_dismiss.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:travibe/features/stories/widgets/story_reply_composer.dart';
import 'package:travibe/core/widgets/options_sheet.dart';
import 'package:travibe/features/stories/widgets/story_other_options_sheet.dart';
import 'package:travibe/features/home/widgets/report_content_flow.dart';
import 'package:travibe/features/stories/cubit/story_likes_cubit.dart';
import 'package:travibe/features/stories/widgets/story_like_button.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/features/stories/widgets/story_glass.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/utils/formatters.dart';
import 'package:travibe/core/widgets/sheet_handle.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/stories/cubit/story_viewers_cubit.dart';
import 'package:travibe/features/stories/widgets/story_viewers_sheet.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/home/widgets/home_user_avatar.dart';
import 'package:travibe/features/stories/cubit/story_viewer_cubit.dart';
import 'package:travibe/features/stories/data/story_model.dart';
import 'package:travibe/features/stories/data/stories_repo.dart';
import 'package:travibe/features/stories/widgets/story_viewer_canvas.dart';
import 'package:travibe/features/profile/screens/profile_screen.dart';
import 'dart:async';
import 'package:travibe/core/constants/feature_flags.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/stories/data/story_audience.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:travibe/features/stories/widgets/story_mention_popover.dart';
import 'package:travibe/core/widgets/user_profile_link.dart';
import 'package:travibe/core/media/app_image_cache.dart';
import 'package:travibe/l10n/l10n.dart';

class StoryViewerScreen extends StatefulWidget {
  const StoryViewerScreen({
    super.key,
    required this.groups,
    required this.initialAuthorId,
    this.repo,
    this.likes,
    this.blocks,
    this.follow,
    this.currentUserId,
    this.onViewed,
    this.onDeleted,
    this.imageProvider,
    this.onOpenProfile,
    this.loadMentionProfile,
    this.onReshare,
    this.onReshared,
    this.enableReshare = kEnableStoryReshare,
    this.duration = const Duration(seconds: 5),
  });
  final List<StoryGroup> groups;
  final int initialAuthorId;
  final StoriesRepo? repo;
  final StoryLikesCubit? likes;
  final BlockCubit? blocks;
  final FollowCubit? follow;
  final int? currentUserId;
  final void Function(int id, int count)? onViewed;
  final void Function(int id)? onDeleted;
  final ImageProvider Function(String url)? imageProvider;

  /// Opens a mentioned user's profile. Defaults to [ProfileScreen.open].
  final Future<void> Function(BuildContext context, int userId)? onOpenProfile;

  /// Name/avatar for the mention popover; defaults to the public profile.
  final StoryMentionProfileLoader? loadMentionProfile;

  /// Reshares [story]. Defaults to `POST /stories/{id}/reshare`; throw to
  /// show an error toast (a [StoryReshareError] carries its own wording).
  final Future<void> Function(BuildContext context, StoryDetail story)?
  onReshare;

  /// After a successful reshare, e.g. to refresh the stories bar.
  final VoidCallback? onReshared;

  /// Reshare button and "reshared from @user" header.
  final bool enableReshare;
  final Duration duration;
  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with WidgetsBindingObserver {
  late final _repo = widget.repo ?? widget.likes?.repo ?? StoriesRepo();
  late final _likes = widget.likes ?? StoryLikesCubit(repo: _repo);
  late final _viewer = StoryViewerCubit(
    groups: widget.groups,
    initialAuthorId: widget.initialAuthorId,
    repo: _repo,
    likes: _likes,
    blocks: widget.blocks,
    currentUserId: widget.currentUserId,
    onViewed: widget.onViewed,
    onDeleted: widget.onDeleted,
    duration: widget.duration,
  );
  bool _closing = false;
  void _close() {
    if (!mounted || _closing) return;
    _closing = true;
    if (_viewer.state.status != StoryViewerStatus.finished) _viewer.finish();
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    // Remove sheets/dialogs belonging to this viewer before removing its route.
    navigator.popUntil((candidate) => candidate == route);
    navigator.pop();
  }

  bool _openingMention = false;

  /// The open mention popover, if any.
  ({int userId, String username, Rect rect, Rect bubble, int request})?
  _popover;
  final _mentionProfiles = <int, StoryMentionProfile>{};

  /// A tap on a resolved `@username` in a text bubble pauses the story and
  /// shows the View profile card under the bubble; unresolved (blocked/unknown)
  /// mentions fall through to normal tap navigation.
  bool _tapMention(Offset point, Size size) {
    final state = _viewer.state;
    final detail = state.detail;
    if (state.status != StoryViewerStatus.ready ||
        detail == null ||
        detail.resharedFrom != null) {
      return false;
    }
    final hit = StoryViewerCanvas.mentionHitAt(state.layers, point, size);
    final userId = hit == null ? null : detail.mentionedUserId(hit.username);
    if (hit == null || userId == null) return false;
    _showPopover(userId, hit);
    return true;
  }

  void _showPopover(int userId, StoryMentionHit hit) {
    if (_closing) return;
    _viewer.pause(true, reason: 'mention-popover');
    setState(
      () => _popover = (
        userId: userId,
        username: hit.username,
        rect: hit.rect,
        bubble: hit.bubble,
        request: _viewer.state.request,
      ),
    );
    if (_mentionProfiles.containsKey(userId)) return;
    final load = widget.loadMentionProfile ?? loadStoryMentionProfile;
    load(userId).then((profile) {
      if (!mounted || profile == null) return;
      setState(() => _mentionProfiles[userId] = profile);
    }, onError: (_) {});
  }

  void _hidePopover() {
    if (_popover == null) return;
    if (mounted) setState(() => _popover = null);
    _viewer.pause(false, reason: 'mention-popover');
  }

  void _viewMentionProfile() {
    final popover = _popover;
    if (popover == null) return;
    // Pause for the profile before releasing the popover's pause.
    _openMention(popover.userId);
    _hidePopover();
  }

  Future<void> _openMention(int userId) async {
    if (_openingMention || _closing) return;
    _openingMention = true;
    try {
      await _openProfile(userId);
    } finally {
      _openingMention = false;
    }
  }

  /// Opens [userId]'s profile with the story paused; resumes on return.
  Future<void> _openProfile(int userId) async {
    _viewer.pause(true, reason: 'profile');
    try {
      await (widget.onOpenProfile?.call(context, userId) ??
          openUserProfile(context, userId));
    } finally {
      if (mounted) _viewer.pause(false, reason: 'profile');
    }
  }

  bool _resharing = false;

  /// Stories this viewer reshared (or can no longer reshare) this session;
  /// their button is hidden even though the loaded detail still says
  /// `can_reshare`.
  final _reshareDone = <int>{};

  bool _showsReshare(StoryDetail detail) =>
      widget.enableReshare &&
      detail.canReshare &&
      !_reshareDone.contains(detail.id) &&
      !_replyActive;

  /// `public` is the API default; a private account reshares to its
  /// followers, which is who can see it anyway.
  Future<void> _defaultReshare(BuildContext context, StoryDetail detail) {
    final private =
        context.read<CurrentUserCubit?>()?.state.profile?.isPrivate == true;
    return _repo.reshare(
      detail.id,
      visibility: private ? StoryAudience.followers : null,
    );
  }

  Future<void> _reshare(StoryDetail detail) async {
    if (_resharing || _closing) return;
    FocusScope.of(context).unfocus();
    setState(() => _resharing = true);
    _viewer.pause(true, reason: 'reshare');
    try {
      await (widget.onReshare ?? _defaultReshare)(context, detail);
      if (!mounted || _closing) return;
      setState(() => _reshareDone.add(detail.id));
      TravibeToast.show(
        context,
        TravibeToastData.success(context.l10n.storyReshared),
      );
      widget.onReshared?.call();
    } catch (error) {
      if (mounted && !_closing) {
        if (error is StoryReshareError && error.reshareGone) {
          setState(() => _reshareDone.add(detail.id));
        }
        TravibeToast.show(
          context,
          TravibeToastData.error(
            error is StoryReshareError
                ? error.message
                : StoryReshareError.fallback,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _resharing = false);
      _viewer.pause(false, reason: 'reshare');
    }
  }

  /// Sends a story reply; true when it was sent. The story stays paused while
  /// the request runs, even if the field loses focus.
  Future<bool> _sendReply(StoryDetail detail, String text) async {
    if (_closing) return false;
    _viewer.pause(true, reason: 'reply-send');
    try {
      await _repo.reply(detail.id, text);
      if (mounted && !_closing) {
        TravibeToast.show(
          context,
          TravibeToastData.success(context.l10n.replySent),
        );
      }
      return true;
    } catch (error) {
      if (mounted && !_closing) {
        TravibeToast.show(
          context,
          TravibeToastData.error(
            error is StoryReplyError ? error.message : StoryReplyError.fallback,
          ),
        );
      }
      return false;
    } finally {
      _viewer.pause(false, reason: 'reply-send');
    }
  }

  bool _ownerSheetOpen = false;
  Future<void> _ownerAction({required bool viewers}) async {
    if (_ownerSheetOpen || !_viewer.ownsCurrent || _viewer.deleting) return;
    _ownerSheetOpen = true;
    _viewer.pause(true, reason: 'owner-sheet');
    final detail = _viewer.state.detail!;
    final request = _viewer.state.request;
    bool currentOwner() =>
        mounted &&
        !_closing &&
        _viewer.ownsCurrent &&
        _viewer.state.request == request &&
        _viewer.state.detail?.id == detail.id;
    try {
      if (viewers) {
        final cubit = StoryViewersCubit(
          storyId: detail.id,
          repo: _viewer.repo,
          isOwner: currentOwner,
          blocks: widget.blocks,
        );
        int? profileId;
        try {
          cubit.refresh();
          // A tapped viewer row closes the sheet with that viewer's id.
          profileId = await showOptionsSheet<int>(
            context,
            isScrollControlled: true,
            builder: (_) => StoryViewersSheet(
              cubit: cubit,
              count: _viewer.state.visibleViewsCount ?? 0,
              follow: widget.follow,
              blocks: widget.blocks,
            ),
          );
        } finally {
          await cubit.close();
        }
        // Still paused by the owner sheet; back from the profile it resumes.
        if (profileId != null && currentOwner()) await _openProfile(profileId);
      } else {
        final delete = await showOptionsSheet<bool>(
          context,
          builder: (sheetContext) => SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                const SheetHandle(),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: Text(
                    context.l10n.deleteStory,
                    style: TextStyle(
                      color: Colors.red,
                      fontFamily: 'Plus Jakarta Sans',
                      fontFamilyFallback: appFontFallback,
                    ),
                  ),
                  onTap: () => Navigator.pop(sheetContext, true),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
        if (delete != true || !mounted || !currentOwner()) return;
        final confirmed = await showGlassConfirmDialog(
          context,
          title: context.l10n.deleteStory2,
          message: context.l10n.storyWillRemoved,
          confirmLabel: context.l10n.commonDelete,
        );
        if (!confirmed || !currentOwner()) return;
        final operation = _viewer.deleteCurrent();
        if (mounted) setState(() {});
        final error = await operation;
        if (mounted && !_closing && error != null) {
          TravibeToast.show(context, TravibeToastData.error(error.message));
        }
      }
    } finally {
      _ownerSheetOpen = false;
      _viewer.pause(false, reason: 'owner-sheet');
      if (mounted && !_closing) setState(() {});
    }
  }

  bool _otherSheetOpen = false;
  bool _replyActive = false;
  int? _replyStory;
  void _replyFocus(bool active) {
    // Rebuild so swipe-down is off while typing a reply.
    if (mounted && active != _replyActive) {
      setState(() => _replyActive = active);
    } else {
      _replyActive = active;
    }
    _viewer.pause(active, reason: 'reply');
  }

  Future<void> _otherOptions() async {
    final state = _viewer.state;
    final detail = state.detail;
    if (_otherSheetOpen ||
        detail == null ||
        detail.isMine ||
        detail.userId == widget.currentUserId ||
        state.status != StoryViewerStatus.ready) {
      return;
    }
    FocusScope.of(context).unfocus();
    _otherSheetOpen = true;
    _viewer.pause(true, reason: 'other-sheet');
    final request = state.request;
    bool current() =>
        mounted &&
        !_closing &&
        _viewer.state.request == request &&
        _viewer.state.detail?.id == detail.id;
    var report = false;
    try {
      await showOptionsSheet<void>(
        context,
        builder: (_) => StoryOtherOptionsSheet(
          userId: detail.userId.toString(),
          name: detail.user.name,
          blocks: widget.blocks,
          canAct: current,
          onReport: () => report = true,
        ),
      );
      // Stays paused while the reason sheet is open.
      if (report && current() && mounted) {
        await reportContentFlow(
          context,
          noun: 'story',
          send: (submission) => _repo.report(
            detail.id,
            submission.reason,
            description: submission.description,
          ),
        );
      }
    } finally {
      _otherSheetOpen = false;
      _viewer.pause(false, reason: 'other-sheet');
    }
  }

  int _imageRequest = -1;
  ImageProvider? _image;
  ImageProvider _imageFor(StoryViewerState state) {
    if (_imageRequest != state.request) {
      _imageRequest = state.request;
      _image =
          widget.imageProvider?.call(state.detail!.media.url!) ??
          appNetworkImage(state.detail!.media.url!);
    }
    return _image!;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _viewer.pause(
        WidgetsBinding.instance.lifecycleState != null &&
            WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed,
        reason: 'lifecycle',
      );
      _viewer.start();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _viewer.pause(state != AppLifecycleState.resumed, reason: 'lifecycle');
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewer.close();
    if (widget.likes == null) _likes.close();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<StoryViewerCubit, StoryViewerState>(
    bloc: _viewer,
    listener: (context, state) {
      if (_popover != null && _popover!.request != state.request) {
        _hidePopover();
      }
      if (_replyStory != state.detail?.id) {
        _replyStory = state.detail?.id;
        if (_replyActive) _replyFocus(false);
      }
      if (state.status == StoryViewerStatus.finished) {
        _close();
      }
    },
    builder: (context, state) => PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _closing = true;
          if (_viewer.state.status != StoryViewerStatus.finished) {
            _viewer.finish();
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: SwipeDownDismiss(
          enabled: !_replyActive && !_closing,
          onDragChanged: (dragging) => _viewer.pause(dragging, reason: 'drag'),
          onDismiss: _close,
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                fit: StackFit.expand,
                children: [
                  if (state.status == StoryViewerStatus.ready) ...[
                    StoryViewerCanvas(
                      key: ValueKey(state.request),
                      image: _imageFor(state),
                      layers: state.layers,
                      // A reshare's mentions aren't resolved: plain text.
                      highlightMentions: state.detail?.resharedFrom == null,
                      onReady: () => _viewer.imageDisplayed(state.request),
                      onError: () => _viewer.imageFailed(state.request),
                    ),
                    if (!state.imageReady)
                      const Center(child: CircularProgressIndicator()),
                  ],
                  Positioned.fill(
                    child: Listener(
                      onPointerCancel: (_) => _viewer.pause(false),
                      child: GestureDetector(
                        key: const ValueKey('story-viewer-taps'),
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) {
                          if (_tapMention(
                            details.localPosition,
                            constraints.biggest,
                          )) {
                            return;
                          }
                          // Arabic reads right to left: right is back.
                          final left =
                              details.localPosition.dx <
                              constraints.maxWidth / 2;
                          left ==
                                  (Directionality.of(context) ==
                                      TextDirection.ltr)
                              ? _viewer.previous()
                              : _viewer.next();
                        },
                        onLongPressStart: (_) => _viewer.pause(true),
                        onLongPressEnd: (_) => _viewer.pause(false),
                        onLongPressCancel: () => _viewer.pause(false),
                      ),
                    ),
                  ),
                  if (state.status == StoryViewerStatus.loading)
                    const Center(child: CircularProgressIndicator()),
                  if (state.status == StoryViewerStatus.failure)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              state.error!.message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontFamilyFallback: appFontFallback,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              key: const ValueKey('story-viewer-retry'),
                              onPressed: _viewer.retry,
                              child: Text(context.l10n.commonRetry),
                            ),
                            TextButton(
                              key: const ValueKey('story-viewer-skip'),
                              onPressed: _viewer.next,
                              child: Text(context.l10n.nextStory),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (state.status == StoryViewerStatus.ready &&
                      !state.detail!.isMine &&
                      state.detail!.userId != widget.currentUserId)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
                      child: SafeArea(
                        top: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_showsReshare(state.detail!)) ...[
                              _ReshareButton(
                                busy: _resharing,
                                onPressed: () => _reshare(state.detail!),
                              ),
                              const SizedBox(height: 16),
                            ],
                            Row(
                              key: const ValueKey('story-other-controls'),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: StoryReplyComposer(
                                    key: ValueKey(state.detail!.id),
                                    storyId: state.detail!.id,
                                    onActiveChanged: _replyFocus,
                                    onSend: (text) =>
                                        _sendReply(state.detail!, text),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StoryLikeButton(
                                  detail: state.detail!,
                                  likes: _likes,
                                  onError: (error) {
                                    if (mounted &&
                                        !_closing &&
                                        _viewer.state.request ==
                                            state.request) {
                                      TravibeToast.show(
                                        context,
                                        TravibeToastData.error(error.message),
                                      );
                                    }
                                  },
                                ),
                                const SizedBox(width: 8),
                                StoryGlass(
                                  child: SizedBox.square(
                                    dimension: 48,
                                    child: IconButton(
                                      key: const ValueKey(
                                        'story-other-options',
                                      ),
                                      tooltip: context.l10n.storyOptions,
                                      icon: const Icon(
                                        Icons.more_vert,
                                        color: Colors.white,
                                      ),
                                      onPressed: _otherOptions,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (state.status == StoryViewerStatus.ready &&
                      _viewer.ownsCurrent)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: SafeArea(
                        top: false,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: StoryGlass(
                                  key: const ValueKey('story-views-glass'),
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      key: const ValueKey('story-views'),
                                      borderRadius: BorderRadius.circular(999),
                                      onTap: _viewer.deleting
                                          ? null
                                          : () => _ownerAction(viewers: true),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SvgPicture.asset(
                                              'assets/images/interactions/eye.svg',
                                              width: 24,
                                              height: 24,
                                              excludeFromSemantics: true,
                                            ),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text(
                                                '${state.visibleViewsCount ?? 0}',
                                                semanticsLabel: countLabel(
                                                  state.visibleViewsCount ?? 0,
                                                  context.l10n.viewsSpoken,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontFamily:
                                                      'Plus Jakarta Sans',
                                                  fontFamilyFallback:
                                                      appFontFallback,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            const Icon(
                                              Icons.keyboard_arrow_down,
                                              color: Colors.white,
                                              size: 24,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            StoryGlass(
                              key: const ValueKey('story-options-glass'),
                              child: Material(
                                type: MaterialType.transparency,
                                child: IconButton(
                                  key: const ValueKey('story-owner-options'),
                                  tooltip: context.l10n.storyOptions,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 48,
                                    height: 48,
                                  ),
                                  onPressed: _viewer.deleting
                                      ? null
                                      : () => _ownerAction(viewers: false),
                                  icon: _viewer.deleting
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.more_vert,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            for (var i = 0; i < state.count; i++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    end: i == state.count - 1 ? 0 : 4,
                                  ),
                                  child: LinearProgressIndicator(
                                    key: ValueKey('story-progress-$i'),
                                    minHeight: 3,
                                    borderRadius: BorderRadius.circular(2),
                                    backgroundColor: Colors.white30,
                                    value: i < state.index
                                        ? 1
                                        : i > state.index
                                        ? 0
                                        : state.progress,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (state.detail != null)
                              Expanded(
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: StoryGlass(
                                    key: const ValueKey('story-author-glass'),
                                    child: Padding(
                                      padding:
                                          const EdgeInsetsDirectional.fromSTEB(
                                            12,
                                            8,
                                            16,
                                            8,
                                          ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          HomeUserAvatar(
                                            url: state.detail!.user.avatarUrl,
                                            size: 36,
                                          ),
                                          const SizedBox(width: 10),
                                          Flexible(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  state.detail!.user.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontFamily:
                                                        'Plus Jakarta Sans',
                                                    fontFamilyFallback:
                                                        appFontFallback,
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                if (state.detail!.createdAt !=
                                                    null)
                                                  _postingTime(state.detail!),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            else
                              const Spacer(),
                            const SizedBox(width: 8),
                            IconButton(
                              key: const ValueKey('story-viewer-close'),
                              tooltip: context.l10n.closeStory,
                              onPressed: _close,
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_popover != null &&
                      state.status == StoryViewerStatus.ready)
                    Positioned.fill(
                      child: StoryMentionPopover(
                        anchor: _popover!.bubble,
                        target: _popover!.rect,
                        canvas: constraints.biggest,
                        username: _popover!.username,
                        profile: _mentionProfiles[_popover!.userId],
                        onViewProfile: _viewMentionProfile,
                        onDismiss: _hidePopover,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  static const _timeStyle = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontFamilyFallback: appFontFallback,
    color: Colors.white70,
    fontSize: 12,
  );

  /// "12h", or "12h • reshared from @user" (tap: the original author's
  /// profile). Never links to the source story, which may have expired.
  Widget _postingTime(StoryDetail detail) {
    final time = timeAgo(detail.createdAt);
    final from = widget.enableReshare ? detail.resharedFrom?.user : null;
    final handle = from?.username?.trim();
    final label = Text(
      from == null
          ? time
          : context.l10n.resharedFrom(
              time,
              handle == null || handle.isEmpty ? from.name : handle,
            ),
      key: const ValueKey('story-posting-time'),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _timeStyle,
    );
    if (from == null) return label;
    return Semantics(
      button: true,
      label: context.l10n.resharedFromOpenProfile(from.name),
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('story-reshared-from'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _openMention(from.id),
        child: label,
      ),
    );
  }
}

/// Orange "Reshare" pill above the reply bar (Figma
/// `mentioned_viewer_reshare.png`).
class _ReshareButton extends StatelessWidget {
  const _ReshareButton({required this.busy, required this.onPressed});
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    key: const ValueKey('story-reshare'),
    onPressed: busy ? null : onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: DarkColors.primaryColor,
      foregroundColor: Colors.white,
      disabledBackgroundColor: DarkColors.primaryColor,
      disabledForegroundColor: Colors.white,
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontFamilyFallback: appFontFallback,
        fontSize: 18,
        fontWeight: FontWeight.w500,
      ),
    ),
    icon: busy
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : const Icon(Icons.repeat_rounded, size: 22),
    label: Text(context.l10n.reshare),
  );
}
