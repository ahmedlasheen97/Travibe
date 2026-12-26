import 'package:travibe/core/cubit/cursor_list_cubit.dart';
import 'package:travibe/core/models/cursor_pagination.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/data/post_follow_reads.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';

/// A cursor-paginated list of reels.
class ReelsListCubit extends CursorListCubit<PostModel> {
  /// The Reels tab.
  ReelsListCubit.feed({ReelsRepo? repo, FollowCubit? follows})
    : this._(repo ?? ReelsRepo(), null, follows);

  /// One profile's reels.
  ReelsListCubit.ofUser(int userId, {ReelsRepo? repo, FollowCubit? follows})
    : this._(repo ?? ReelsRepo(), userId, follows);

  ReelsListCubit._(this.repo, int? userId, FollowCubit? follows)
    : super(
        loadPage: (cursor) => _load(
          () => userId == null
              ? repo.feed(cursor: cursor)
              : repo.ofUser(userId, cursor: cursor),
          follows,
        ),
        idOf: (reel) => reel.id,
      );

  final ReelsRepo repo;

  /// Shares the follow state of each page's authors with the whole app.
  static Future<CursorPage<PostModel>> _load(
    Future<CursorPage<PostModel>> Function() request,
    FollowCubit? follows,
  ) async {
    final read = follows?.startRead();
    final page = await request();
    if (read != null) follows?.acceptReads(followReadsOf(page.items), read);
    return page;
  }
}
