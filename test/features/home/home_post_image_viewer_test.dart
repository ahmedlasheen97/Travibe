import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/post_card.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/root.dart';
import '../../helpers/post_image_viewer_checks.dart';
import 'home_experience_fixtures.dart';

PostModel photoPost(int id) => PostModel.fromJson({
  'id': id,
  'user_id': 7,
  'user': {'id': 7, 'name': 'Maya', 'is_following': true},
  'content': 'Post $id',
  'media': postMediaJson(),
});

void main() {
  late EmptyPostsRepo posts;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('home-post-images');
    posts = EmptyPostsRepo()
      ..explorePosts = [photoPost(11)]
      ..followingPosts = [photoPost(21)];
  });
  tearDown(() => PreferencesManager().clear());

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final account = AccountRepo();
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Root(
            postsRepo: posts,
            homeAccountRepo: account,
            followRepo: PeopleRepo(account)..suggestions = [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder card(String id) =>
      find.byWidgetPredicate((w) => w is PostCard && w.postId == id);

  testWidgets('Home Explore: a post image opens the chat media viewer', (
    tester,
  ) async {
    await show(tester);
    await expectImageTapOpensChatViewer(tester, card: card('11'));
  });

  testWidgets('Home Following: a post image opens the chat media viewer', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.text('Following'));
    await tester.pumpAndSettle();
    await expectImageTapOpensChatViewer(tester, card: card('21'));
  });
}
