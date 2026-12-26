import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';

/// The authors' relations a page of posts carries, for
/// [FollowCubit.acceptReads]: only those the server sent. On the Following
/// timeline ([followingTimeline]) a missing flag still means following.
Map<String, FollowSnapshot> followReadsOf(
  Iterable<PostModel> posts, {
  bool followingTimeline = false,
}) => {
  for (final post in posts)
    if (post.user.id.isNotEmpty)
      if (post.user.followKnown)
        post.user.id: (
          following: post.user.isFollowing,
          requested: post.user.followRequested,
        )
      else if (followingTimeline)
        post.user.id: (following: true, requested: false),
};
