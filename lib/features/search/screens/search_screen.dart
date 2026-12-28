import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/app_refresh_scroll_view.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/core/widgets/recent_searches_section.dart';
import 'package:travibe/core/widgets/user_profile_link.dart';
import 'package:travibe/features/search/data/recent_search.dart';
import 'package:travibe/core/widgets/error_retry_view.dart';
import 'package:travibe/features/home/widgets/suggested_users_section.dart';
import 'package:travibe/features/search/cubit/search_cubit.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/follow/cubit/follow_users_cubit.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import 'package:travibe/features/follow/widgets/follow_action_builder.dart';
import 'package:travibe/features/search/data/search_repo.dart';
import 'package:travibe/features/search/widgets/person_result_tile.dart';
import 'package:travibe/features/search/widgets/search_field.dart';
import 'package:travibe/features/search/widgets/search_post_results.dart';
import 'package:travibe/features/search/widgets/search_tabs.dart';
import 'package:travibe/l10n/l10n.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({
    super.key,
    this.repo,
    this.onOpenProfile,
    this.onOpenPost,
  });
  final SearchRepo? repo;

  /// Opens a post result; defaults to the Post screen.
  final ValueChanged<PostModel>? onOpenPost;

  /// Opens a person's profile by id; defaults to the profile screen.
  final ValueChanged<String>? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final source = repo ?? SearchRepo();
    return BlocProvider<SearchCubit>(
      create: (context) =>
          SearchCubit(repo: source, follows: context.read<FollowCubit?>())
            ..loadRecents(),
      child: _SearchView(
        repo: source,
        onOpenProfile: onOpenProfile,
        onOpenPost: onOpenPost,
      ),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView({required this.repo, this.onOpenProfile, this.onOpenPost});
  final SearchRepo repo;
  final ValueChanged<String>? onOpenProfile;
  final ValueChanged<PostModel>? onOpenPost;

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  late final FollowUsersCubit _suggestions;
  late Future<String> _viewerId;

  @override
  void initState() {
    super.initState();
    _viewerId = widget.repo.getCurrentUserId();
    _suggestions = FollowUsersCubit(
      type: FollowListType.suggested,
      repo: context.read<FollowCubit>().repo,
    )..load();
  }

  @override
  void dispose() {
    _suggestions.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocListener<BlockCubit, BlockState>(
    listenWhen: (previous, current) =>
        previous.unblockRevision != current.unblockRevision,
    listener: (context, _) {
      final search = context.read<SearchCubit>();
      if (search.state.canSearch) search.retry();
    },
    child: BlocBuilder<SearchCubit, SearchState>(
      builder: (context, state) {
        final cubit = context.read<SearchCubit>();

        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            leading: const BackButtonWidget(),
            title: Text(
              context.l10n.commonSearch,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                SizedBox(height: AppSizes.h8),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSizes.pw20),
                  child: SearchField(
                    controller: cubit.searchController,
                    onChanged: cubit.onQueryChanged,
                    onSubmitted: (_) {
                      FocusScope.of(context).unfocus();
                      cubit.submit();
                    },
                    onClear: cubit.clearQuery,
                  ),
                ),
                SizedBox(height: AppSizes.h16),
                Expanded(
                  child: state.hasInput
                      ? _buildResults(context, state, cubit)
                      : _buildIdle(state, cubit),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  // ---------------- nothing typed: recents + suggestions ----------------

  void _openRecent(RecentSearch recent, SearchCubit cubit) {
    if (!recent.isPerson) {
      FocusScope.of(context).unfocus();
      cubit.selectRecent(recent);
      return;
    }
    cubit.touchRecent(recent);
    final open = widget.onOpenProfile;
    open != null
        ? open(recent.userId!)
        : openUserProfile(context, recent.userId);
  }

  Widget _buildIdle(SearchState state, SearchCubit cubit) {
    return AppRefreshScrollView(
      onRefresh: _suggestions.load,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: AppSizes.pw20),
          sliver: SliverList.list(
            children: [
              if (state.recentSearches.isNotEmpty) ...[
                RecentSearchesSection<RecentSearch>(
                  items: state.recentSearches,
                  labelOf: (recent) => recent.text,
                  onSelect: (recent) => _openRecent(recent, cubit),
                  onRemove: cubit.removeRecent,
                  onClearAll: cubit.clearRecents,
                ),
                SizedBox(height: AppSizes.h24),
              ],
              FutureBuilder<String>(
                future: _viewerId,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: AppSpinner(large: true));
                  }
                  if (snapshot.hasError || snapshot.data == null) {
                    return ErrorRetryView(
                      message: context.l10n.unableLoadAccountTryAgain,
                      onRetry: () => setState(() {
                        _viewerId = widget.repo.getCurrentUserId();
                      }),
                    );
                  }
                  return SuggestedUsersSection(
                    compact: true,
                    currentUserId: snapshot.data,
                    cubit: _suggestions,
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------- typing: tabs + results ----------------

  Widget _buildResults(
    BuildContext context,
    SearchState state,
    SearchCubit cubit,
  ) {
    return Column(
      children: [
        SearchTabs(selected: state.tab, onSelected: cubit.setTab),
        const SizedBox(height: 8),
        Expanded(
          child: state.isTooShort
              ? _message(context.l10n.typeAtLeast3CharactersSearch)
              : state.isTooLong
              ? _message(context.l10n.useNoMoreThan100Characters)
              : state.tab == SearchTab.people
              ? _buildPeople(state, cubit)
              : SearchPostResults(state: state, onOpen: widget.onOpenPost),
        ),
      ],
    );
  }

  Widget _buildPeople(SearchState state, SearchCubit cubit) {
    switch (state.status) {
      case SearchStatus.failure:
        return ErrorRetryView(
          message: state.errorMessage,
          onRetry: cubit.retry,
        );

      case SearchStatus.loaded:
        if (state.people.isEmpty) {
          return _message(context.l10n.noPeopleFound2(state.searchTerm));
        }
        return BlocBuilder<BlockCubit, BlockState>(
          builder: (context, block) {
            final people = state.people
                .where(
                  (user) => !block.isBlocked(user.id, fallback: user.isBlocked),
                )
                .toList();
            if (people.isEmpty) {
              return _message(context.l10n.noPeopleFound2(state.searchTerm));
            }
            return NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.pixels >=
                    notification.metrics.maxScrollExtent - 300) {
                  cubit.loadMorePeople();
                }
                return false;
              },
              child: AppRefreshScrollView(
                onRefresh: () => refreshSearch(context),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    sliver: SliverList.separated(
                      itemCount:
                          people.length +
                          (state.isLoadingMore ||
                                  state.paginationError.isNotEmpty
                              ? 1
                              : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index >= people.length) {
                          if (state.paginationError.isNotEmpty) {
                            return ErrorRetryView(
                              message: state.paginationError,
                              onRetry: () => cubit.loadMorePeople(retry: true),
                            );
                          }
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(child: AppSpinner()),
                          );
                        }
                        final user = people[index];
                        return FollowActionBuilder(
                          key: ValueKey(user.id),
                          userId: user.id,
                          initialFollowing: user.isFollowing,
                          initialRequested: user.followRequested,
                          builder: (context, relation, pending, onToggle) =>
                              PersonResultTile(
                                user: user.copyWith(
                                  isFollowing: relation.isFollowing,
                                  followRequested: relation.isRequested,
                                ),
                                followsYou:
                                    context
                                        .read<FollowCubit>()
                                        .state
                                        .followsYou[user.id] ??
                                    user.followsYou,
                                onTap: int.tryParse(user.id) == null
                                    ? null
                                    : () {
                                        cubit.recordPerson(user);
                                        final open = widget.onOpenProfile;
                                        if (open != null) return open(user.id);
                                        openUserProfile(context, user.id);
                                      },
                                isFollowingPending: pending,
                                onFollowTap: onToggle,
                              ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );

      case SearchStatus.idle:
      case SearchStatus.loading:
        return const Center(child: AppSpinner(large: true));
    }
  }

  Widget _message(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
