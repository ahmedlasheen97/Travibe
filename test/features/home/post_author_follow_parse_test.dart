import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/features/home/data/post_model.dart';

PostAuthorModel parse(Map<String, dynamic> extra) =>
    PostAuthorModel.fromJson({'id': 7, 'name': 'Maya', ...extra});

void main() {
  test('missing is_following and follow_status is unknown, not "Follow"', () {
    final author = parse({});
    expect(author.followKnown, isFalse);
    expect(parse({'is_following': null}).followKnown, isFalse);
  });

  test('is_following alone is known', () {
    expect(parse({'is_following': false}).followKnown, isTrue);
    expect(parse({'is_following': true}).isFollowing, isTrue);
  });

  test('follow_status wins over the booleans', () {
    final following = parse({'follow_status': 'following'});
    expect((following.followKnown, following.isFollowing), (true, true));
    final requested = parse({
      'follow_status': 'requested',
      'is_following': true,
    });
    expect(requested.isFollowing, isFalse);
    expect(requested.followRequested, isTrue);
    final none = parse({'follow_status': 'none', 'follow_requested': true});
    expect((none.isFollowing, none.followRequested), (false, false));
    expect(none.followKnown, isTrue);
  });

  test('an unrecognised follow_status falls back to is_following', () {
    final author = parse({'follow_status': 'blocked', 'is_following': true});
    expect((author.followKnown, author.isFollowing), (true, true));
    expect(parse({'follow_status': 'blocked'}).followKnown, isFalse);
  });
}
