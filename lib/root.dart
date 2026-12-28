import 'package:travibe/core/network/reconnect_monitor.dart';
import 'package:travibe/features/buddies/cubit/buddies_filters_cubit.dart';
import 'package:travibe/features/stories/cubit/story_likes_cubit.dart';
import 'package:travibe/features/stories/cubit/stories_cubit.dart';
import 'package:travibe/core/widgets/upload_progress_ring.dart';
import 'package:travibe/features/calls/widgets/call_host.dart';
import 'package:travibe/features/chats/widgets/chat_reverb_host.dart';
import 'package:travibe/features/chats/data/chat_reverb_service.dart';
import 'package:travibe/features/chats/cubit/chat_unread_cubit.dart';
import 'dart:async';
import 'package:travibe/core/deeplinks/deep_links.dart';
import 'package:travibe/features/buddies/data/buddies_repo.dart';
import 'package:travibe/features/home/cubit/post_activity_cubit.dart';
import 'package:travibe/features/home/cubit/hidden_posts_cubit.dart';
import 'package:travibe/features/saved/cubit/saves_cubit.dart';
import 'package:travibe/features/saved/cubit/saved_posts_cubit.dart';
import 'package:travibe/features/likes/cubit/likes_cubit.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import 'package:travibe/features/follow_requests/cubit/incoming_requests_cubit.dart';
import 'package:travibe/features/follow_requests/data/follow_requests_repo.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/notifications/push_notifications_host.dart';
import 'package:travibe/core/navigation/bottom_nav_visibility.dart';
import 'package:travibe/core/navigation/app_cubits.dart';
import 'package:flutter_svg/svg.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/widgets/liquid_glass_bottom_nav.dart';
import 'package:travibe/features/buddies/screens/buddies_screen.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/data/reel_transport.dart';
import 'package:travibe/features/reels/data/reel_limits.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/reels/screens/reel_camera_screen.dart';
import 'package:travibe/features/reels/screens/reels_screen.dart';
import 'package:travibe/features/reels/widgets/create_options_sheet.dart';
import 'package:travibe/features/reels/widgets/reel_upload_toast.dart';
import 'package:travibe/features/home/screens/home_screen.dart';
import 'package:travibe/features/profile/screens/profile_screen.dart';
import 'package:travibe/features/profile/data/profile_repo.dart';
import 'package:travibe/features/create_post/screens/create_post_screen.dart';
import 'package:travibe/features/create_post/data/create_post_repo.dart';
import 'package:travibe/features/create_post/data/post_image_picker.dart';
import 'package:travibe/features/create_post/cubit/post_upload_cubit.dart';
import 'package:travibe/features/create_post/widgets/discard_post_dialog.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/home/data/posts_repo.dart';
import 'package:travibe/features/home/data/home_account_repo.dart';
import 'package:travibe/features/stories/data/stories_repo.dart';
import 'package:travibe/features/stories/cubit/story_upload_cubit.dart';
import 'package:travibe/features/stories/widgets/story_upload_toast.dart';
import 'package:travibe/features/stories/widgets/discard_story_dialog.dart';
import 'package:travibe/core/navigation/my_profile_tab.dart';
import 'package:travibe/features/onboarding/cubit/session_revalidator.dart';
import 'package:travibe/features/profile/screens/session_exit.dart';
import 'package:travibe/core/notifications/notification_soft_ask.dart';
import 'package:travibe/core/updates/app_update_host.dart';
import 'package:travibe/features/calls/cubit/call_cubit.dart';
import 'package:travibe/l10n/l10n.dart';

class Root extends StatefulWidget {
  const Root({
    super.key,
    this.createPostRepo,
    this.postsRepo,
    this.homeAccountRepo,
    this.followRepo,
    this.buddiesRepo,
    this.profileRepo,
    this.mediaUploads,
    this.postImagePicker,
    this.storiesRepo,
    this.followRequestsRepo,
    this.revalidateSession = false,
    this.sessionRevalidator,
    this.afterProfileSetup = false,
    this.homeReconnectMonitor,
    this.reelsRepo,
    this.reelTransport,
    this.createReel,
  });
  final CreatePostRepo? createPostRepo;
  final ReelsRepo? reelsRepo;
  final ReelTransport Function()? reelTransport;

  /// Test seam for the record/pick → New Reel flow.
  final Future<ReelDraft?> Function(BuildContext context)? createReel;
  final PostsRepo? postsRepo;
  final HomeAccountRepo? homeAccountRepo;

  /// Test seam for Home's reconnect signal (defaults to the platform one).
  final ReconnectMonitor? homeReconnectMonitor;
  final FollowRepo? followRepo;
  final BuddiesRepo? buddiesRepo;
  final ProfileRepo? profileRepo;
  final MediaUploadFactory? mediaUploads;
  final PostImagePicker? postImagePicker;
  final StoriesRepo? storiesRepo;
  final FollowRequestsRepo? followRequestsRepo;

  /// Startup entered Home offline; confirm the session once reachable.
  final bool revalidateSession;
  final SessionRevalidator? sessionRevalidator;

  /// Opened right after Profile Setup finished or was skipped: offer the
  /// notifications soft ask once.
  final bool afterProfileSetup;

  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  PushNotificationsCoordinator? _push;
  DeepLinkCoordinator? _deepLinks;
  ChatReverbService? _reverb;
  ChatUnreadCubit? _chatUnread;
  CallHostState? _calls;
  StreamSubscription<BlockState>? _reverbBlocks;
  SessionRevalidator? _revalidator;
  AppLifecycleListener? _lifecycle;
  late final AppLifecycleListener _reelLifecycle;

  @override
  void initState() {
    super.initState();
    // Own-user rows in sheets and pushed screens open this Profile tab.
    MyProfileTab.attach(this, _showMyProfile);
    // Unfinished reels continue after a restart, and when the app is back.
    _reelLifecycle = AppLifecycleListener(onShow: _reelUploads.refresh);
    unawaited(_reelUploads.restore());
    // Profiles (and other screens) pushed outside Root's subtree still get
    // these cubits through openUserProfile / ProfileScreen.open.
    AppCubits.attach(this, (
      current: context.read<CurrentUserCubit?>(),
      saves: _saves,
      savedPosts: _savedPosts,
      likes: _likes,
      activity: _activity,
      hidden: _hidden,
      follow: _followCubit,
      block: _blockCubit,
      incoming: _incoming,
      stories: _stories,
      storyLikes: _storyLikes,
      reelUploads: _reelUploads,
    ));
    if (widget.revalidateSession) {
      final revalidator = _revalidator =
          widget.sessionRevalidator ?? SessionRevalidator();
      _lifecycle = AppLifecycleListener(onResume: revalidator.retryNow);
      revalidator.start(
        onSignedOut: () {
          if (mounted) openSignedOutScreen(context);
        },
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_incoming.sync());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final unread = ChatReverbScope.unreadOf(context);
    if (!identical(unread, _chatUnread)) {
      _chatUnread?.detach(this);
      _chatUnread = unread;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(unread, _chatUnread)) unread?.attach(this);
      });
    }
    final reverb = ChatReverbScope.maybeOf(context);
    if (!identical(_reverb, reverb)) {
      _reverb?.detach(this);
      unawaited(_reverbBlocks?.cancel() ?? Future.value());
      _reverb = reverb;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !identical(_reverb, reverb)) return;
        reverb?.blockedUsers({
          ..._blockCubit.state.blockedIds,
          ..._blockCubit.state.pending,
        });
        reverb?.attach(this);
      });
      _reverbBlocks = _blockCubit.stream.listen(
        (state) =>
            reverb?.blockedUsers({...state.blockedIds, ...state.pending}),
      );
    }
    final calls = CallScope.maybeOf(context);
    if (!identical(calls, _calls)) {
      _calls?.detach(this);
      _calls = calls;
      // After the first frame, so a ringing call opens above the Root shell.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(calls, _calls)) {
          calls?.attach(this, _blockCubit);
        }
      });
    }
    final links = DeepLinksScope.maybeOf(context);
    if (!identical(links, _deepLinks)) {
      _deepLinks?.detach(this);
      _deepLinks = links;
      // After the first frame, so a post/profile opens above the Root shell.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(links, _deepLinks)) {
          // Below Root's providers, so opened screens share Follow/Block/etc.
          links?.attach(
            this,
            _shellKey.currentContext ?? context,
            showMyProfile: _showMyProfile,
          );
        }
      });
    }
    final next = PushNotificationsScope.maybeOf(context);
    if (identical(next, _push)) return;
    _push?.detach(this);
    _push = next;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(next, _push)) {
        next?.attach(
          this,
          context,
          follow: _followCubit,
          incoming: _incoming,
          // It may be `reel_published` or `reel_failed`.
          onActivity: _reelUploads.refresh,
        );
        if (next != null && widget.afterProfileSetup) {
          unawaited(
            NotificationSoftAsk.maybeShow(
              context,
              NotificationPromptTrigger.afterSetup,
              push: next.service,
            ),
          );
        }
      }
    });
  }

  late final _followCubit = FollowCubit(repo: widget.followRepo);
  late final _incoming = IncomingRequestsCubit(
    repo: widget.followRequestsRepo,
    follow: _followCubit,
    currentUser: () => mounted ? context.read<CurrentUserCubit?>() : null,
  );
  late final _saves = SavesCubit(repo: widget.postsRepo);
  late final _savedPosts = SavedPostsCubit(
    saves: _saves,
    follows: _followCubit,
    blocks: _blockCubit,
    activity: _activity,
    likes: _likes,
  );
  final _likes = LikesCubit();
  final _activity = PostActivityCubit();
  late final _hidden = HiddenPostsCubit(
    repo: widget.postsRepo ?? PostsRepo(),
    feeds: [],
  );
  late final _postUploads = PostUploadCubit(
    repo: widget.createPostRepo,
    uploads: widget.mediaUploads,
  );
  late final _storyUploads = StoryUploadCubit(
    repo: widget.storiesRepo,
    uploads: widget.mediaUploads,
  );
  late final _reelUploads = ReelUploadCubit(
    repo: widget.reelsRepo,
    transport: widget.reelTransport,
  );
  final _reelsRefreshes = ValueNotifier<int>(0);
  final _publications = ValueNotifier<int>(0);
  final _homeRefreshes = ValueNotifier<int>(0);

  /// Fires when the user switches back to Home from another tab.
  final _homeReturns = ValueNotifier<int>(0);

  /// Unread badges re-checked on a Home tap are skipped if this fresh.
  static const _badgeFreshFor = Duration(seconds: 15);
  final _buddiesRefreshes = ValueNotifier<int>(0);
  final _profileRefreshes = ValueNotifier<int>(0);
  final Set<int> _visitedTabs = {0};
  final _shellKey = GlobalKey();
  bool _openingComposer = false;
  late final _blockCubit = BlockCubit(follow: _followCubit);

  /// Applied Buddies filters, kept for the session across listing/search.
  final _buddiesFilters = BuddiesFiltersCubit();

  /// The one source of active Stories for Home's row and every profile ring;
  /// publishing, viewing, deleting and expiry all update it in place.
  late final _stories = StoriesCubit(
    repo: widget.storiesRepo,
    blocks: _blockCubit,
  );
  late final _storyLikes = StoryLikesCubit(repo: _stories.repo);

  @override
  void dispose() {
    MyProfileTab.detach(this);
    AppCubits.detach(this);
    _lifecycle?.dispose();
    _reelLifecycle.dispose();
    _revalidator?.dispose();
    _push?.detach(this);
    _deepLinks?.detach(this);
    _reverb?.detach(this);
    _chatUnread?.detach(this);
    _calls?.detach(this);
    unawaited(_reverbBlocks?.cancel() ?? Future.value());
    _postUploads.close();
    _storyUploads.close();
    _reelUploads.close();
    _reelsRefreshes.dispose();
    _storyLikes.close();
    _stories.close();
    _publications.dispose();
    _homeRefreshes.dispose();
    _homeReturns.dispose();
    _buddiesRefreshes.dispose();
    _profileRefreshes.dispose();
    _navVisibility.dispose();
    _toasts.dispose();
    _savedPosts.close();
    _saves.close();
    _likes.close();
    _activity.close();
    _hidden.close();
    _blockCubit.close();
    _buddiesFilters.close();
    _incoming.close();
    _followCubit.close();
    super.dispose();
  }

  int _currentIndex = 0;
  final _navVisibility = BottomNavVisibility();
  final _toasts = TravibeToastController();

  late final List<Widget> screens = [
    HomeScreen(
      postsRepo: widget.postsRepo,
      publicationSignal: _publications,
      refreshSignal: _homeRefreshes,
      returnSignal: _homeReturns,
      accountRepo: widget.homeAccountRepo,
      storiesRepo: widget.storiesRepo,
      reconnectMonitor: widget.homeReconnectMonitor,
    ),
    ReelsScreen(repo: widget.reelsRepo, refreshSignal: _reelsRefreshes),
    SizedBox(),
    BuddiesScreen(refreshSignal: _buddiesRefreshes, repo: widget.buddiesRepo),
    ProfileScreen(
      profileRepo: widget.profileRepo,
      postsRepo: widget.postsRepo,
      reelsRepo: widget.reelsRepo,
      refreshSignal: _profileRefreshes,
      storiesRepo: widget.storiesRepo,
    ),
  ];

  final List<String> _outlineIcons = [
    'assets/images/home/home.svg',
    'assets/images/home/reels.svg',
    '',
    'assets/images/home/profile-2user.svg',
    'assets/images/home/user.svg',
  ];

  final List<String> _filledIcons = [
    'assets/images/home/home2.svg',
    'assets/images/home/reels2.svg',
    '',
    'assets/images/home/profile-2user2.svg',
    'assets/images/home/user2.svg',
  ];

  @override
  Widget build(BuildContext context) {
    final navHeight = LiquidGlassBottomNav.heightOf(context);
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _saves),
        BlocProvider.value(value: _savedPosts),
        BlocProvider.value(value: _likes),
        BlocProvider.value(value: _activity),
        BlocProvider.value(value: _hidden),
        BlocProvider.value(value: _followCubit),
        BlocProvider.value(value: _incoming),
        BlocProvider.value(value: _blockCubit),
        BlocProvider.value(value: _buddiesFilters),
        BlocProvider.value(value: _postUploads),
        BlocProvider.value(value: _storyUploads),
        BlocProvider.value(value: _reelUploads),
        BlocProvider.value(value: _stories),
        BlocProvider.value(value: _storyLikes),
      ],
      child: MultiBlocListener(
        key: _shellKey,
        listeners: [
          BlocListener<PostUploadCubit, PostUploadState>(
            listener: _onPostUpload,
          ),
          BlocListener<StoryUploadCubit, StoryUploadState>(
            listener: _onStoryUpload,
          ),
          BlocListener<ReelUploadCubit, ReelUploadState>(
            listener: _onReelUpload,
          ),
        ],
        child: BottomNavScope(
          visibility: _navVisibility,
          barHeight: navHeight,
          child: TravibeToastScope(
            controller: _toasts,
            // Android back on another tab goes to Home first; on Home it
            // leaves the app.
            child: PopScope(
              canPop: _currentIndex == 0,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) _showTab(0);
              },
              child: Scaffold(
                extendBody: true,
                // The comments keyboard must not resize the reel behind it.
                resizeToAvoidBottomInset: _currentIndex != 1,
                body: Stack(
                  children: [
                    NotificationListener<ScrollNotification>(
                      onNotification: _navVisibility.handleScroll,
                      // Fixed clearance: extendBody's animated inset would relayout
                      // the tabs on every frame of the slide.
                      child: Builder(
                        builder: (context) => MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            padding: MediaQuery.paddingOf(
                              context,
                            ).copyWith(bottom: navHeight),
                            viewPadding: MediaQuery.viewPaddingOf(
                              context,
                            ).copyWith(bottom: safeBottom),
                          ),
                          child: IndexedStack(
                            index: _currentIndex,
                            children: [
                              for (var i = 0; i < screens.length; i++)
                                _visitedTabs.contains(i)
                                    ? TickerMode(
                                        enabled: i == _currentIndex,
                                        child: screens[i],
                                      )
                                    : const SizedBox.shrink(),
                            ],
                          ),
                        ),
                      ),
                    ),
                    AppUpdateHost(
                      toasts: _toasts,
                      calls: context.read<CallCubit?>(),
                    ),
                    TravibeToastHost(
                      controller: _toasts,
                      visibility: _navVisibility,
                      navHeight: navHeight,
                      safeBottom: safeBottom,
                    ),
                  ],
                ),
                bottomNavigationBar: HideableBottomBar(
                  visibility: _navVisibility,
                  child: LiquidGlassBottomNav(
                    navigation: BottomNavigationBar(
                      currentIndex: _currentIndex,
                      onTap: (value) {
                        _navVisibility.show();
                        if (value == 0) {
                          _push?.refreshCountIfStale(_badgeFreshFor);
                          unawaited(
                            _chatUnread?.refreshIfStale(_badgeFreshFor) ??
                                Future.value(),
                          );
                        }
                        if (value == 2) {
                          _showCreateOptions();
                          return;
                        }
                        if (value == 0 && _currentIndex == 0) {
                          _homeRefreshes.value++;
                          return;
                        }
                        if (value == 1 && _currentIndex == 1) {
                          _reelsRefreshes.value++;
                          return;
                        }
                        if (value == 3 && _currentIndex == 3) {
                          _buddiesRefreshes.value++;
                          return;
                        }
                        if (value == 4 && _currentIndex == 4) {
                          _profileRefreshes.value++;
                          return;
                        }
                        if (value == 0 && _currentIndex != 0) {
                          _homeReturns.value++;
                        }
                        setState(() {
                          _currentIndex = value;
                          _visitedTabs.add(value);
                        });
                      },
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      items: [
                        for (int i = 0; i < 5; i++)
                          if (i == 2)
                            BottomNavigationBarItem(
                              icon: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFFE45C10,
                                      ).withValues(alpha: 0.6),
                                      blurRadius: 10,
                                      spreadRadius: 0,
                                      offset: Offset.zero,
                                    ),
                                  ],
                                ),
                                child: SvgPicture.asset(
                                  'assets/images/home/Component 53 (1).svg',
                                  width: AppSizes.w42,
                                  height: AppSizes.h42,
                                ),
                              ),
                              label: ' ',
                            )
                          else
                            BottomNavigationBarItem(
                              icon: SvgPicture.asset(
                                i == _currentIndex
                                    ? _filledIcons[i]
                                    : _outlineIcons[i],
                                width: 22,
                                height: 22,
                              ),
                              label: [
                                context.l10n.tabHome,
                                context.l10n.tabReels,
                                '',
                                context.l10n.tabBuddies,
                                context.l10n.tabProfile,
                              ][i],
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A link to the signed-in user's own profile opens the Profile tab.
  void _showMyProfile() => _showTab(4);

  void _showTab(int index) {
    final rootRoute = ModalRoute.of(context);
    Navigator.of(context).popUntil(
      (route) => rootRoute == null ? route.isFirst : route == rootRoute,
    );
    if (!mounted) return;
    setState(() {
      _currentIndex = index;
      _visitedTabs.add(index);
    });
    _navVisibility.show();
  }

  static const _uploadToast = 'upload';

  void _onPostUpload(BuildContext context, PostUploadState state) {
    switch (state) {
      case PostUploading(:final progress):
        // Same ring as Story and profile-picture uploads.
        _toasts.setSticky(
          _uploadToast,
          TravibeToastData.info(
            context.l10n.uploadingYourPost,
            leading: UploadProgressRing(
              progress: progress,
              ringKey: const ValueKey('post-upload-progress'),
            ),
          ),
        );
      case PostUploadFailed(:final overImageLimit, :final message):
        _toasts.setSticky(
          _uploadToast,
          TravibeToastData.error(
            overImageLimit ? message : context.l10n.couldntPublishPost,
            actionLabel: overImageLimit ? null : context.l10n.commonRetry,
            onAction: overImageLimit ? null : _postUploads.retry,
            onClose: () async {
              if (await showDiscardPostDialog(this.context)) {
                _postUploads.discard();
              }
            },
          ),
        );
      case PostUploadDone(:final post):
        _toasts.setSticky(_uploadToast, null);
        // Home stays mounted, so its existing Cubits and scroll/tab state survive.
        _publications.value++;
        _activity.published(post);
        _toasts.show(
          TravibeToastData.success(context.l10n.postPublishedSuccessfully),
        );
      case PostUploadIdle():
        _toasts.setSticky(_uploadToast, null);
    }
  }

  static const _storyUploadToast = 'story-upload';

  void _onStoryUpload(BuildContext context, StoryUploadState state) {
    _toasts.setSticky(
      _storyUploadToast,
      storyUploadToast(
        state,
        onRetry: _storyUploads.retry,
        onPostWithoutMentions: _storyUploads.retryWithoutMentions,
        onDiscard: () async {
          if (await showDiscardStoryDialog(this.context)) {
            _storyUploads.discard();
          }
        },
      ),
    );
    if (state is StoryUploadDone) {
      unawaited(_stories.refresh());
      _toasts.show(storyDoneToast(state));
    }
  }

  Future<void> _discardReel(String jobId) async {
    if (!await showDiscardReelDialog(context)) return;
    final error = await _reelUploads.discard(jobId);
    if (mounted && error != null) {
      _toasts.show(TravibeToastData.error(error.message));
    }
  }

  /// Sticky toasts shown for reels, by job.
  final _reelToasts = <String>{};

  int _reelsPublished = 0;

  /// Uploading and failed reels keep a toast. Processing can take hours, so
  /// it is announced once after the upload; My Reels shows it until then.
  void _onReelUpload(BuildContext context, ReelUploadState state) {
    final shown = <String>{};
    for (final job in state.jobs) {
      final key = 'reel-upload-${job.id}';
      if (job.phase == ReelJobPhase.processing) {
        if (_reelToasts.contains(key)) {
          _toasts.show(TravibeToastData.info(context.l10n.reelProcessing));
        }
        continue;
      }
      shown.add(key);
      _toasts.setSticky(
        key,
        reelUploadToast(
          job,
          onRetry: () => retryReel(this.context, _reelUploads, job),
          onContinue: () => _reelUploads.continueOnMobileData(job.id),
          onDiscard: () => _discardReel(job.id),
        ),
      );
    }
    for (final key in _reelToasts.difference(shown)) {
      _toasts.setSticky(key, null);
    }
    _reelToasts
      ..clear()
      ..addAll(shown);
    state.deleted.forEach(_activity.postDeleted);
    if (state.publishedRevision > _reelsPublished) {
      _activity.published(state.published!);
      _toasts.show(TravibeToastData.success(context.l10n.reelPublished));
    }
    _reelsPublished = state.publishedRevision;
  }

  /// "+": Figma has no frame for choosing between the two.
  Future<void> _showCreateOptions() async {
    final choice = await CreateOptionsSheet.show(context);
    if (!mounted || choice == null) return;
    await (choice == CreateOption.post ? _createPost() : _createReel());
  }

  Future<void> _createReel() async {
    if (_openingComposer) return;
    _openingComposer = true;
    try {
      final create = widget.createReel;
      final draft = create != null
          ? await create(context)
          : await ReelCameraScreen.open(
              context,
              repo: widget.reelsRepo,
              canRecord: _calls?.bannerVisible.value != true,
            );
      if (!mounted || draft == null) return;
      final wait = await askToWaitForWifi(context, draft.size);
      if (mounted) {
        _reelUploads.enqueue(
          draft.copyWith(wifiOnly: wait ?? ReelLimits.wifiOnly(draft.size)),
        );
      }
    } finally {
      _openingComposer = false;
    }
  }

  Future<void> _createPost() async {
    if (_openingComposer) return;
    _openingComposer = true;
    try {
      final draft = await CreatePostScreen.open(
        context,
        repo: widget.createPostRepo,
        picker: widget.postImagePicker,
      );
      if (!mounted || draft == null) return;
      setState(() => _currentIndex = 0);
      _navVisibility.show();
      // The composer is already closed; the toast reports upload progress.
      _postUploads.enqueue(draft);
    } finally {
      _openingComposer = false;
    }
  }
}
