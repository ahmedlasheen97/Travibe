import 'package:travibe/core/widgets/top_glow_background.dart';
import 'package:travibe/core/constants/feature_flags.dart';
import 'package:travibe/features/stories/widgets/open_story_viewer.dart';
import 'package:travibe/features/stories/data/story_model.dart';
import 'package:travibe/features/stories/cubit/stories_cubit.dart';
import 'package:travibe/features/stories/cubit/user_stories_cubit.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/core/widgets/profile_picture_viewer.dart';
import 'package:travibe/features/stories/widgets/start_add_story.dart';
import 'package:travibe/features/stories/widgets/your_story_button.dart';
import 'package:travibe/features/stories/data/stories_repo.dart';
import 'package:travibe/features/stories/cubit/story_upload_cubit.dart';
import 'package:travibe/features/chats/data/chat_repository.dart';
import 'package:travibe/features/profile/widgets/other_profile_actions.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/features/home/cubit/hidden_posts_cubit.dart';
import 'package:travibe/features/home/cubit/post_activity_cubit.dart';
import 'package:travibe/features/home/cubit/posts_cubit.dart';
import 'package:travibe/features/home/data/posts_repo.dart';
import 'package:travibe/features/profile/widgets/profile_posts_scope.dart';
import 'package:travibe/features/profile/widgets/profile_posts_sliver.dart';
import 'package:travibe/features/reels/cubit/reels_list_cubit.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/reels/widgets/profile_reels_sliver.dart';
import 'package:travibe/features/saved/cubit/saves_cubit.dart';
import 'package:travibe/features/saved/cubit/saved_posts_cubit.dart';
import 'package:travibe/features/saved/widgets/saved_posts_sliver.dart';
import 'package:travibe/features/likes/cubit/likes_cubit.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/widgets/travibe_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/navigation/app_cubits.dart';
import 'package:travibe/core/widgets/platform_scroll_physics.dart';
import 'package:travibe/core/navigation/bottom_nav_visibility.dart';
import 'package:travibe/features/profile/screens/edit_profile_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/reference/nationality_labels.dart';
import 'package:travibe/l10n/l10n.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/error_retry_view.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/follow/screens/follow_users_screen.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import 'package:travibe/features/profile/cubit/profile_cubit.dart';
import 'package:travibe/features/profile/widgets/profile_picture_upload_toast.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:travibe/features/profile/data/profile_model.dart';
import 'package:travibe/features/profile/data/profile_repo.dart';
import 'package:travibe/features/profile/widgets/about_section.dart';
import 'package:travibe/features/profile/widgets/profile_action_buttons.dart';
import 'package:travibe/features/follow/widgets/follows_you_badge.dart';
import 'package:travibe/features/profile/widgets/profile_avatar.dart';
import 'package:travibe/features/profile/widgets/profile_header_info.dart';
import 'package:travibe/features/profile/widgets/profile_saved_sub_tabs.dart';
import 'package:travibe/features/profile/widgets/profile_shimmer.dart';
import 'package:travibe/features/profile/widgets/profile_stats.dart';
import 'package:travibe/features/profile/widgets/profile_tabs.dart';
import 'package:travibe/features/profile/widgets/follow_request_card.dart';
import 'package:travibe/features/profile/widgets/private_profile_locked.dart';
import 'package:travibe/features/profile/widgets/profile_top_bar.dart';
import 'package:travibe/features/shares/data/post_share_actions.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.userId,
    this.profileRepo,
    this.postsRepo,
    this.reelsRepo,
    this.chatRepository,
    this.refreshSignal,
    this.storiesRepo,
  });

  /// Null loads the authenticated full profile; otherwise loads a public profile.
  final int? userId;
  final ProfileRepo? profileRepo;
  final PostsRepo? postsRepo;
  final ReelsRepo? reelsRepo;
  final ChatRepository? chatRepository;
  final ValueListenable<int>? refreshSignal;

  /// Used by my profile's "+" (add story) flow; defaults to the real repo.
  final StoriesRepo? storiesRepo;

  static final _openProfiles = Expando<Set<int>>();

  /// Preserve Root's session controllers across Navigator routes.
  static Future<void> open(
    BuildContext context, {
    int? userId,
    ProfileRepo? profileRepo,
    PostsRepo? postsRepo,
  }) {
    final navigator = Navigator.of(context);
    final active = _openProfiles[navigator] ??= <int>{};
    final target = userId ?? -1;
    if (!active.add(target)) return Future.value();
    // Always the app's shared cubits (⋮, Message, Follow need them), even
    // when [context] is above Root or inside another pushed route.
    final provide = captureAppCubits(context);
    return navigator
        .push<void>(
          MaterialPageRoute(
            settings: RouteSettings(
              name: userId == null ? 'my-profile' : 'user-profile/$userId',
            ),
            builder: (_) => provide(
              ProfileScreen(
                userId: userId,
                profileRepo: profileRepo,
                postsRepo: postsRepo,
              ),
            ),
          ),
        )
        .whenComplete(() => active.remove(target));
  }

  @override
  Widget build(BuildContext context) {
    final sharedStories = context.read<StoriesCubit?>();
    Widget profileFor(int? session) => MultiBlocProvider(
      key: ValueKey((userId, session)),
      providers: [
        BlocProvider<ProfileCubit>(
          create: (context) => ProfileCubit(
            profileRepo: profileRepo,
            userId: userId,
            currentUser: context.read<CurrentUserCubit?>(),
          )..loadProfile(),
        ),
        // Another user's ring, even when they aren't in my Stories bar.
        if (userId case final id? when sharedStories != null)
          BlocProvider<UserStoriesCubit>(
            create: (context) => UserStoriesCubit(
              userId: id,
              repo: storiesRepo ?? sharedStories.repo,
              blocks: context.read<BlockCubit?>(),
            ),
          ),
      ],
      child: _ProfileView(
        postsRepo: postsRepo,
        reelsRepo: reelsRepo,
        chatRepository: chatRepository,
        refreshSignal: refreshSignal,
        storiesRepo: storiesRepo,
      ),
    );

    Widget withSaved(BuildContext context) {
      final profile = BlocBuilder<SavesCubit, SavesState>(
        buildWhen: (before, after) => before.session != after.session,
        builder: (_, state) => profileFor(state.session),
      );
      return userId != null || context.read<SavedPostsCubit?>() != null
          ? profile
          : BlocProvider<SavedPostsCubit>(
              create: (context) => SavedPostsCubit(
                saves: context.read<SavesCubit>(),
                blocks: context.read<BlockCubit?>(),
                activity: context.read<PostActivityCubit>(),
                likes: context.read<LikesCubit>(),
                follows: context.read<FollowCubit?>(),
              ),
              child: profile,
            );
    }

    if (context.read<SavesCubit?>() != null &&
        context.read<LikesCubit?>() != null &&
        context.read<PostActivityCubit?>() != null &&
        context.read<HiddenPostsCubit?>() != null) {
      return withSaved(context);
    }
    return MultiBlocProvider(
      providers: [
        if (context.read<SavesCubit?>() == null)
          BlocProvider(create: (_) => SavesCubit(repo: postsRepo)),
        if (context.read<LikesCubit?>() == null)
          BlocProvider(create: (_) => LikesCubit()),
        if (context.read<PostActivityCubit?>() == null)
          BlocProvider(create: (_) => PostActivityCubit()),
        if (context.read<HiddenPostsCubit?>() == null)
          BlocProvider(
            create: (_) =>
                HiddenPostsCubit(repo: postsRepo ?? PostsRepo(), feeds: []),
          ),
      ],
      child: Builder(builder: withSaved),
    );
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView({
    this.postsRepo,
    this.reelsRepo,
    this.chatRepository,
    this.refreshSignal,
    this.storiesRepo,
  });

  final ReelsRepo? reelsRepo;
  final StoriesRepo? storiesRepo;
  final ValueListenable<int>? refreshSignal;
  final PostsRepo? postsRepo;
  final ChatRepository? chatRepository;
  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  ProfileTab _selectedTab = ProfileTab.posts;
  int _savedSubTab = 0;

  /// Hotels is hidden behind [kShowSavedHotels]; Saved then shows Posts only.
  int get _savedSub => kShowSavedHotels ? _savedSubTab : 0;
  StreamSubscription<FollowState>? _followSubscription;
  StreamSubscription<ProfileState>? _profileSubscription;
  StreamSubscription<BlockState>? _blockSubscription;
  StreamSubscription<StoryUploadState>? _storyUploadSubscription;
  StreamSubscription<ProfileState>? _userStoriesSubscription;
  Animation<double>? _coveredBy;
  BlockCubit? _block;
  BuildContext? _contentContext;
  Future<void>? _refreshRequest;
  bool _refreshing = false;

  void _retap() {
    final content = _contentContext;
    if (content != null && content.mounted) unawaited(_refresh(content));
  }

  @override
  void didUpdateWidget(covariant _ProfileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal == widget.refreshSignal) return;
    oldWidget.refreshSignal?.removeListener(_retap);
    widget.refreshSignal?.addListener(_retap);
  }

  Future<void> _refresh(BuildContext content) {
    if (_refreshRequest != null) return _refreshRequest!;
    final profile = content.read<ProfileCubit>();
    final loaded = profile.state;
    if (loaded is! ProfileLoaded) return Future.value();
    final locked = profile.userId != null && loaded.profile.isLocked;
    final session = PreferencesManager().sessionRevision;
    setState(() => _refreshing = true);
    final requests = <Future<void>>[
      // Join an already-running profile request rather than superseding it.
      profile.loadProfile(),
      if (_selectedTab == ProfileTab.posts && !locked)
        content.read<PostsCubit>().refresh(),
      if (_selectedTab == ProfileTab.reels && !locked)
        content.read<ReelsListCubit>().refresh(),
      if (_selectedTab == ProfileTab.saved &&
          _savedSub == 0 &&
          profile.userId == null)
        content.read<SavedPostsCubit>().load(),
      // The shared Stories source: this profile's ring and Home's row.
      if (content.read<StoriesCubit?>() case final stories?) stories.refresh(),
      _loadUserStories(),
    ];
    final request = Future.wait(requests).then<void>((_) {});
    _refreshRequest = request;
    return request.whenComplete(() {
      if (!mounted || session != PreferencesManager().sessionRevision) return;
      _refreshRequest = null;
      setState(() => _refreshing = false);
    });
  }

  /// Another user's Stories (`GET /users/{user}/stories`) for the ring when
  /// they aren't in my Stories bar. Locked private profiles show none.
  Future<void> _loadUserStories() {
    final userStories = context.read<UserStoriesCubit?>();
    final state = context.read<ProfileCubit>().state;
    if (userStories == null || state is! ProfileLoaded) return Future.value();
    final profile = state.profile;
    final id = int.tryParse(profile.id);
    if (id != userStories.userId || profile.isLocked) {
      userStories.clear();
      return Future.value();
    }
    return userStories.load(
      StoryAuthor(
        id: id!,
        name: profile.name ?? profile.username ?? '',
        avatarUrl: profile.avatarUrl,
        username: profile.username,
      ),
    );
  }

  /// A route pushed over this profile was popped: refresh the ring.
  void _coverChanged(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && mounted) {
      unawaited(_loadUserStories());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.read<UserStoriesCubit?>() == null) return;
    final coveredBy = ModalRoute.of(context)?.secondaryAnimation;
    if (identical(coveredBy, _coveredBy)) return;
    _coveredBy?.removeStatusListener(_coverChanged);
    _coveredBy = coveredBy?..addStatusListener(_coverChanged);
  }

  @override
  void initState() {
    super.initState();
    widget.refreshSignal?.addListener(_retap);
    final cubit = context.read<ProfileCubit>();
    if (context.read<UserStoriesCubit?>() != null) {
      // First load, then again whenever what I may see can change.
      Object? seenKey;
      void storiesFor(ProfileState state) {
        if (state is! ProfileLoaded) return;
        final p = state.profile;
        final key = (p.id, p.isLocked, p.isFollowing, p.isBlocked);
        if (key == seenKey) return;
        seenKey = key;
        unawaited(_loadUserStories());
      }

      storiesFor(cubit.state);
      _userStoriesSubscription = cubit.stream.listen(storiesFor);
    }
    final follow = context.read<FollowCubit?>();
    _block = context.read<BlockCubit?>();
    if (cubit.userId == null) {
      // A background Story upload (from Home or this profile) finished.
      _storyUploadSubscription = context
          .read<StoryUploadCubit?>()
          ?.stream
          .listen((state) {
            if (state is StoryUploadDone && !cubit.isClosed) cubit.refresh();
          });
    }
    var followRevision = follow?.state.revision;
    _followSubscription = follow?.stream.listen((state) {
      if (state.revision == followRevision) return;
      followRevision = state.revision;
      if (_block?.state.blocked[cubit.userId?.toString()] != true) {
        cubit.refresh();
      }
    });
    final id = cubit.userId?.toString();
    if (id != null && follow != null) {
      // Share the profile's confirmed relationship with every post card.
      void seed(ProfileState state) {
        if (state is! ProfileLoaded || state.profile.isMe == true) return;
        follow.seed(
          state.profile.id,
          following: state.profile.isFollowing,
          followsYou: state.profile.followsYou,
          requested: state.profile.followRequested,
        );
      }

      seed(cubit.state);
      _profileSubscription = cubit.stream.listen(seed);
    }
    if (id != null) {
      var blocked = _block?.state.blocked[id];
      if (blocked == true) cubit.publicProfileUnavailable();
      _blockSubscription = _block?.stream.listen((state) {
        final next = state.blocked[id];
        if (next == blocked) return;
        blocked = next;
        if (next == true) {
          cubit.publicProfileUnavailable();
        } else {
          cubit.refresh();
        }
      });
    }
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_retap);
    _followSubscription?.cancel();
    _profileSubscription?.cancel();
    _blockSubscription?.cancel();
    _storyUploadSubscription?.cancel();
    _userStoriesSubscription?.cancel();
    _coveredBy?.removeStatusListener(_coverChanged);
    super.dispose();
  }

  /// The picture, ringed (same as Home) while this user has an active Story I
  /// can see in the shared Stories source. Tapping it: my own with a story →
  /// Home's "You" menu without its add row (View my Story / View profile
  /// picture); another user's with a story → their Stories; no story → the
  /// full-screen picture. My "+" badge always adds a story.
  Widget _avatar(ProfileModel profile) {
    final mine = context.read<ProfileCubit>().userId == null;
    Widget avatar(StoryGroup? group) {
      final url = profile.avatarUrl;
      final picture = url == null || url.isEmpty
          ? null
          : () => openProfilePictureViewer(context, url);
      final story = group != null && group.stories.isNotEmpty
          ? () => _openStories(profile, group)
          : null;
      final menu = mine && story != null;
      final avatar = ProfileAvatar(
        imageUrl: url,
        stories: group?.stories ?? const [],
        onTap: menu ? null : story ?? picture,
        onAddStory: mine ? () => _addStory(profile) : null,
      );
      if (!menu) return avatar;
      // The badge's own GestureDetector is deeper, so "+" still wins its tap.
      return YourStoryButton(
        key: const ValueKey('profile-story-menu'),
        group: group,
        currentUserId: int.tryParse(profile.id),
        onViewStory: story,
        onViewPicture: picture,
        onTapWithoutStory: picture ?? () {},
        viewStoryLabel: context.l10n.viewMyStory,
        showAddStory: false,
        semanticsLabel: context.l10n.myProfilePicture,
        child: avatar,
      );
    }

    final stories = context.read<StoriesCubit?>();
    if (stories == null) return avatar(null);
    final id = int.tryParse(profile.id);
    final userStories = context.read<UserStoriesCubit?>();
    return BlocBuilder<StoriesCubit, StoriesState>(
      bloc: stories,
      builder: (_, _) {
        final shared = stories.groupOf(id);
        if (shared != null || userStories == null) return avatar(shared);
        // Not in my bar (e.g. not followed): their own list, with the
        // shared source's confirmed views so the ring greys after viewing.
        return BlocBuilder<UserStoriesCubit, StoryGroup?>(
          bloc: userStories,
          builder: (_, group) => avatar(stories.reconcileGroup(group)),
        );
      },
    );
  }

  /// Same opener and order as Home's Stories row; someone outside my bar
  /// plays alone from [group].
  Future<void> _openStories(ProfileModel profile, StoryGroup group) {
    final mine = context.read<ProfileCubit>().userId == null;
    return openStoriesOf(
      context,
      authorId: group.user.id,
      fallbackOwnerId: mine ? profile.id : null,
      fallbackSession: PreferencesManager().sessionRevision,
      fallback: mine ? null : group,
    ).whenComplete(() {
      if (mounted) unawaited(_loadUserStories());
    });
  }

  /// The same picker → editor → upload flow as Home, opened over Profile.
  /// With the app's upload queue, Root shows the toast and the listener in
  /// [initState] refreshes; otherwise the editor publishes and calls back.
  Future<void> _addStory(ProfileModel profile) => startAddStory(
    context,
    avatarUrl: profile.avatarUrl,
    storiesRepo: widget.storiesRepo,
    onPublished: () async {
      final cubit = context.read<ProfileCubit>();
      try {
        await cubit.refresh();
      } finally {
        if (mounted) {
          TravibeToast.show(
            context,
            TravibeToastData.success(context.l10n.storyPublishedSuccessfully),
          );
        }
      }
    },
  );

  /// One green toast after Save Changes; the refreshed profile (picture
  /// included) reaches every screen through ProfileCubit/CurrentUserCubit.
  Future<void> _editProfile(BuildContext context, ProfileModel profile) async {
    final toast = TravibeToast.of(context);
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => EditProfileScreen(
          profile: profile,
          owner: context.read<ProfileCubit>(),
        ),
      ),
    );
    if (saved == true) toast.present(profileUpdatedToast);
  }

  Future<void> _shareMyProfile(Uri url, Rect origin) async {
    try {
      await PostShareActions(verifiedPostUri: url).moreOptions(origin);
    } catch (_) {
      if (!mounted) return;
      TravibeToast.show(
        context,
        TravibeToastData.error(context.l10n.unableShareProfileTryAgain),
      );
    }
  }

  Widget _unavailable() => ErrorRetryView(
    message: context.l10n.profileUnavailable,
    onRetry: () => context.read<ProfileCubit>().refresh(),
  );

  Widget _profileOptions() => BlocBuilder<ProfileCubit, ProfileState>(
    builder: (context, state) =>
        state is ProfileLoaded && state.profile.isMe != true
        ? OtherProfileActions(
            key: ValueKey(('profile-options', state.profile.id)),
            profile: state.profile,
            repository: widget.chatRepository,
            optionsOnly: true,
          )
        : const SizedBox.shrink(),
  );

  @override
  Widget build(BuildContext context) => TopGlowBackground(
    mirrorInRtl: false,
    color: DarkColors.backgroundColor,
    fadeOnScroll: true,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: context.read<ProfileCubit>().userId == null
          ? null
          : AppBar(
              // Transparent so the top glow shows behind the title.
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              leading: Navigator.of(context).canPop()
                  ? const BackButtonWidget()
                  : null,
              centerTitle: true,
              title: Text(
                context.l10n.profileTitle,
                style: TextStyle(color: Colors.white, fontSize: AppSizes.sp18),
              ),
              actions: [
                if (_block case final block?)
                  BlocBuilder<BlockCubit, BlockState>(
                    bloc: block,
                    builder: (context, blocks) {
                      final id = context.read<ProfileCubit>().userId.toString();
                      // A blocked profile body is unavailable; keep ⋮ so the
                      // viewer can unblock from here.
                      return blocks.blocked[id] == true
                          ? BlockedProfileOptionsButton(
                              key: ValueKey(('profile-unblock', id)),
                              userId: id,
                            )
                          : _profileOptions();
                    },
                  )
                else
                  _profileOptions(),
              ],
            ),
      body: SafeArea(
        // Inside Root the content runs under the hideable bottom bar.
        bottom: BottomNavScope.bottomInsetOf(context) == 0,
        child: Stack(
          children: [
            Column(
              children: [
                if (context.read<ProfileCubit>().userId == null) ...[
                  SizedBox(height: AppSizes.h8),
                  const ProfileTopBar(),
                ],
                Expanded(
                  child: TopGlowEdgeFade(
                    child: BlocBuilder<ProfileCubit, ProfileState>(
                      builder: (context, state) {
                        _contentContext = null;
                        final id = context
                            .read<ProfileCubit>()
                            .userId
                            ?.toString();
                        if (state is ProfileUnavailable ||
                            (id != null && _block?.state.blocked[id] == true)) {
                          return _unavailable();
                        }
                        if (state is ProfileLoaded) {
                          final authorId =
                              context.read<ProfileCubit>().userId ??
                              int.tryParse(state.profile.id);
                          if (authorId == null || authorId < 1) {
                            return _unavailable();
                          }
                          return ProfilePostsScope(
                            key: ValueKey(authorId),
                            userId: authorId,
                            repo: widget.postsRepo,
                            reelsRepo: widget.reelsRepo,
                            builder: (context) {
                              _contentContext = context;
                              return RefreshIndicator.noSpinner(
                                onRefresh: () => _refresh(context),
                                child: _buildContent(state),
                              );
                            },
                          );
                        }
                        if (state is ProfileFailure) {
                          return ErrorRetryView(
                            message: state.errorMessage,
                            onRetry: () =>
                                context.read<ProfileCubit>().loadProfile(),
                          );
                        }
                        return const ProfileShimmer();
                      },
                    ),
                  ),
                ),
              ],
            ),
            if (_refreshing)
              Positioned(
                // Header is 8px + 44px. This uses its existing lower clearance
                // and the avatar's 20px gap; it reserves no layout height.
                top: context.read<ProfileCubit>().userId == null
                    ? AppSizes.h8 + AppSizes.h44 + AppSizes.h20 - AppSizes.w30
                    : 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: TravibeLoadingIndicator(
                      key: const ValueKey('profile-refresh-indicator'),
                      size: AppSizes.w30,
                      semanticsLabel: context.l10n.refreshingProfile,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _buildContent(ProfileLoaded state) {
    final profile = state.profile;
    final canOpenConnections =
        _block != null && context.read<FollowCubit?>() != null;
    final canViewSaved = context.read<ProfileCubit>().userId == null;
    final selected = !canViewSaved && _selectedTab == ProfileTab.saved
        ? ProfileTab.posts
        : _selectedTab;
    final isOther =
        context.read<ProfileCubit>().userId != null && profile.isMe != true;
    // Private account I can't see: header and counts only (lists are 403).
    final locked = isOther && profile.isLocked;
    final connections = canOpenConnections && !locked;
    final inset = BottomNavScope.bottomInsetOf(context);
    final ownsInset =
        !locked &&
        switch (selected) {
          ProfileTab.posts || ProfileTab.reels => true,
          ProfileTab.about => false,
          ProfileTab.saved => _savedSub == 0,
        };
    return CustomScrollView(
      key: const PageStorageKey('profile-content'),
      // Native feel per platform (iOS bounces, Android clamps). Always
      // scrollable keeps the top overscroll that drives RefreshIndicator.
      physics: platformRefreshPhysics(context),
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            children: [
              if (state.error != null)
                Padding(
                  padding: EdgeInsets.all(AppSizes.pw12),
                  child: Column(
                    children: [
                      Text(
                        state.error!.message,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      TextButton(
                        onPressed: () => context.read<ProfileCubit>().refresh(),
                        child: Text(context.l10n.commonRetry),
                      ),
                    ],
                  ),
                ),
              SizedBox(height: AppSizes.h20),
              _avatar(profile),
              SizedBox(height: AppSizes.h16),
              ProfileHeaderInfo(
                name: profile.displayName,
                username: profile.username?.isNotEmpty == true
                    ? '@${profile.username}'
                    : '',
                bio: profile.bio ?? '',
              ),
              if (context.read<ProfileCubit>().userId != null &&
                  profile.isMe != true)
                _followsYou(profile),
              SizedBox(height: AppSizes.h20),
              ProfileStats(
                posts: profile.postsCount,
                followers: profile.followersCount,
                following: profile.followingCount,
                onFollowersTap: connections
                    ? () => FollowUsersScreen.open(
                        context,
                        type: FollowListType.followers,
                        userId: profile.id,
                        username: profile.username,
                        followersCount: profile.followersCount,
                        followingCount: profile.followingCount,
                      )
                    : null,
                onFollowingTap: connections
                    ? () => FollowUsersScreen.open(
                        context,
                        type: FollowListType.following,
                        userId: profile.id,
                        username: profile.username,
                        followersCount: profile.followersCount,
                        followingCount: profile.followingCount,
                      )
                    : null,
              ),
              SizedBox(height: AppSizes.h20),
              if (isOther) FollowRequestCard(userId: profile.id),
              if (context.read<ProfileCubit>().userId == null)
                ProfileActionButtons(
                  onEdit: state.refreshing
                      ? null
                      : () => _editProfile(context, profile),
                  onShare: profile.url == null
                      ? null
                      : (origin) => _shareMyProfile(profile.url!, origin),
                ),
              if (context.read<ProfileCubit>().userId != null &&
                  profile.isMe != true)
                OtherProfileActions(
                  key: ValueKey(('profile-actions', profile.id)),
                  profile: profile,
                  repository: widget.chatRepository,
                ),
              SizedBox(height: AppSizes.h24),
              if (!locked) ...[
                ProfileTabs(
                  selected: selected,
                  showSaved: canViewSaved,
                  onTabSelected: (tab) => setState(() => _selectedTab = tab),
                ),
                SizedBox(height: AppSizes.h8),
              ],
              if (!locked && selected == ProfileTab.saved && kShowSavedHotels)
                ProfileSavedSubTabs(
                  selectedIndex: _savedSubTab,
                  onTabSelected: (index) =>
                      setState(() => _savedSubTab = index),
                ),
            ],
          ),
        ),
        if (locked)
          const SliverToBoxAdapter(child: PrivateProfileLocked())
        else if (selected == ProfileTab.about)
          _buildAboutTab(profile)
        else if (selected == ProfileTab.reels)
          ProfileReelsSliver(
            showLoadingIndicators: !_refreshing,
            bottomInset: inset,
            owner:
                context.read<ProfileCubit>().userId == null ||
                profile.isMe == true,
          )
        else if (selected == ProfileTab.saved && _savedSub == 0)
          SavedPostsSliver(
            showLoadingIndicators: !_refreshing,
            bottomInset: inset,
          )
        else if (selected == ProfileTab.posts)
          ProfilePostsSliver(
            showLoadingIndicators: !_refreshing,
            bottomInset: inset,
            owner:
                context.read<ProfileCubit>().userId == null ||
                profile.isMe == true,
          )
        else
          _notLoaded(context.l10n.savedHotelsNotLoadedYet),
        // Posts and Saved own the clearance so their empty state can center
        // above the nav bar without adding scroll height.
        if (!ownsInset) SliverToBoxAdapter(child: SizedBox(height: inset)),
      ],
    );
  }

  Widget _followsYou(ProfileModel profile) {
    final follow = context.read<FollowCubit?>();
    Widget badge(bool value) => value
        ? Padding(
            padding: EdgeInsets.only(top: AppSizes.ph8),
            child: const FollowsYouBadge(),
          )
        : const SizedBox.shrink();
    return follow == null
        ? badge(profile.followsYou == true)
        : BlocBuilder<FollowCubit, FollowState>(
            builder: (_, state) => badge(
              state.followsYou[profile.id] ?? profile.followsYou == true,
            ),
          );
  }

  Widget _notLoaded(String message) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSizes.pw20,
      AppSizes.ph24,
      AppSizes.pw20,
      AppSizes.ph100,
    ),
    sliver: SliverToBoxAdapter(
      child: Center(
        child: Text(message, style: const TextStyle(color: Colors.white70)),
      ),
    ),
  );

  // ---------------- About tab (real data) ----------------
  Widget _buildAboutTab(ProfileModel profile) {
    final location = profile.currentLocation;
    final bio = profile.bio;

    final sections = <Widget>[
      if ((profile.nationality ?? profile.nationalityCode)?.isNotEmpty == true)
        AboutSection(
          title: context.l10n.nationality,
          child: Text(
            profileNationality(profile.nationality, profile.nationalityCode)!,
            style: TextStyle(color: Colors.white70, fontSize: AppSizes.sp14),
          ),
        ),
      if (location != null)
        AboutSection(
          title: context.l10n.location,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on_outlined,
                color: Colors.white54,
                size: AppSizes.w16,
              ),
              SizedBox(width: AppSizes.w4),
              Flexible(
                child: Text(
                  location,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: AppSizes.sp14,
                  ),
                ),
              ),
            ],
          ),
        ),
      if (profile.gender?.trim().isNotEmpty == true)
        AboutSection(
          title: context.l10n.gender,
          child: Text(
            context.l10n.genderValue(profile.gender!),
            style: TextStyle(color: Colors.white70, fontSize: AppSizes.sp14),
          ),
        ),
      if (bio != null && bio.trim().isNotEmpty)
        AboutSection(
          title: context.l10n.bio,
          child: Text(
            bio,
            maxLines: 2,
            softWrap: true,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white70,
              fontSize: AppSizes.sp14,
              height: 1.5,
            ),
          ),
        ),
      if (profile.languages.isNotEmpty)
        AboutSection(
          title: context.l10n.languages,
          child: ChipsRow(items: profile.languages),
        ),
      if (profile.interests.isNotEmpty)
        AboutSection(
          title: context.l10n.interests,
          child: ChipsRow(
            items: profile.interests,
            limitTitle: context.l10n.interests,
          ),
        ),
      if (profile.travelStyles.isNotEmpty)
        AboutSection(
          title: context.l10n.travelStyle,
          child: ChipsRow(items: profile.travelStyles),
        ),
    ];

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: AppSizes.pw20),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          SizedBox(height: AppSizes.h8),
          if (sections.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: AppSizes.ph24),
              child: Center(
                child: Text(
                  context.l10n.noProfileDetailsDisplay,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: AppSizes.sp14,
                  ),
                ),
              ),
            )
          else
            ...sections,
          SizedBox(height: AppSizes.h100),
        ]),
      ),
    );
  }
}
