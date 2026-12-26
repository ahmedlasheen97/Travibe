import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/l10n/l10n.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/models/public_user_model.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/error_retry_view.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/block/widgets/block_user_button.dart';
import 'package:travibe/features/block/widgets/refresh_users_on_unblock.dart';
import 'package:travibe/features/follow/cubit/follow_users_cubit.dart';
import 'package:travibe/features/follow/widgets/people_skeleton.dart';
import 'package:travibe/core/media/app_image_cache.dart';

class BlockedAccountsScreen extends StatelessWidget {
  const BlockedAccountsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        FollowUsersCubit(loadPage: context.read<BlockCubit>().loadUsers)
          ..load(),
    child: RefreshUsersOnUnblock(
      onAnyMutation: true,
      child: Scaffold(
        backgroundColor: DarkColors.backgroundColor,
        appBar: AppBar(
          leading: Navigator.of(context).canPop()
              ? const BackButtonWidget()
              : null,
          title: Text(context.l10n.blockedAccounts),
        ),
        body: BlocBuilder<FollowUsersCubit, FollowUsersState>(
          builder: (context, state) {
            final list = context.read<FollowUsersCubit>();
            if (state.status == FollowUsersStatus.initial ||
                state.status == FollowUsersStatus.loading) {
              return const PeopleSkeleton();
            }
            if (state.status == FollowUsersStatus.failure) {
              return ErrorRetryView(
                message: state.error!.message,
                onRetry: list.load,
              );
            }
            return BlocBuilder<BlockCubit, BlockState>(
              builder: (context, block) {
                final users = state.users
                    .where((u) => block.isBlocked(u.id, fallback: true))
                    .toList();
                return AppRefreshIndicator(
                  onRefresh: list.load,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (event) {
                      if (event.metrics.extentAfter < 300) list.more();
                      return false;
                    },
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Column(
                            children: [
                              if (state.error != null)
                                ErrorRetryView(
                                  message: state.error!.message,
                                  onRetry: list.load,
                                ),
                              if (users.isEmpty)
                                Padding(
                                  padding: EdgeInsets.all(AppSizes.pw24),
                                  child: Text(context.l10n.noBlockedAccounts),
                                ),
                            ],
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSizes.pw20,
                          ),
                          sliver: SliverList.builder(
                            itemCount: users.length,
                            itemBuilder: (context, index) => _BlockedUserTile(
                              user:
                                  block.users[users[index].id] ?? users[index],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Column(
                            children: [
                              if (state.loadingMore)
                                const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              if (state.paginationError != null)
                                ErrorRetryView(
                                  message: state.paginationError!.message,
                                  onRetry: () => list.more(retry: true),
                                ),
                              if (state.hasMore &&
                                  !state.loadingMore &&
                                  state.paginationError == null)
                                TextButton(
                                  onPressed: list.more,
                                  child: Text(context.l10n.commonLoadMore),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    ),
  );
}

class _BlockedUserTile extends StatelessWidget {
  const _BlockedUserTile({required this.user});
  final PublicUserModel user;

  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.only(bottom: AppSizes.ph12),
    padding: EdgeInsets.symmetric(
      horizontal: AppSizes.pw16,
      vertical: AppSizes.ph12,
    ),
    decoration: BoxDecoration(
      color: const Color(0xFF141414),
      borderRadius: BorderRadius.circular(AppSizes.r20),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundImage: user.avatarUrl != null && user.avatarUrl!.isNotEmpty
              ? appNetworkImage(user.avatarUrl!)
              : null,
          child: user.avatarUrl == null || user.avatarUrl!.isEmpty
              ? const Icon(Icons.person)
              : null,
        ),
        SizedBox(width: AppSizes.w12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                user.handle,
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: Colors.white54),
              ),
              if (user.isFollowing)
                Text(
                  context.l10n.followStateFollowing,
                  style: const TextStyle(color: Colors.white54),
                ),
            ],
          ),
        ),
        BlockUserButton(userId: user.id, initialBlocked: true, name: user.name),
      ],
    ),
  );
}
