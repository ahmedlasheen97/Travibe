import 'package:travibe/core/cubit/cursor_list_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';

/// A cursor-paginated list of reels.
class ReelsListCubit extends CursorListCubit<PostModel> {
  /// The Reels tab.
  ReelsListCubit.feed({ReelsRepo? repo}) : this._(repo ?? ReelsRepo(), null);

  /// One profile's reels.
  ReelsListCubit.ofUser(int userId, {ReelsRepo? repo})
    : this._(repo ?? ReelsRepo(), userId);

  ReelsListCubit._(this.repo, int? userId)
    : super(
        loadPage: (cursor) => userId == null
            ? repo.feed(cursor: cursor)
            : repo.ofUser(userId, cursor: cursor),
        idOf: (reel) => reel.id,
      );

  final ReelsRepo repo;
}
