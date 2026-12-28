import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/post_card.dart';
import 'package:travibe/core/widgets/tap_target_region.dart';

void main() {
  setUpAll(() async {
    // Real digit widths.
    await (FontLoader(
          'Plus Jakarta Sans',
        )..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf')))
        .load();
  });

  final taps = <String>[];
  setUp(taps.clear);

  Future<void> show(
    WidgetTester tester, {
    required String likes,
    bool detail = false,
    bool responsive = true,
    TextDirection direction = TextDirection.ltr,
    bool counted = true,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: SingleChildScrollView(
                child: PostCard(
                  postId: '1',
                  name: 'A',
                  avatar: null,
                  time: '1m',
                  text: 'x',
                  likes: likes,
                  comments: '3',
                  responsive: responsive,
                  detailPresentation: detail,
                  onOpen: () => taps.add('open'),
                  onLikeTap: () => taps.add('like'),
                  onLikesCountTap: counted ? () => taps.add('likers') : null,
                  onCommentsTap: () => taps.add('comments'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Rect rect(WidgetTester tester, String key) =>
      tester.getRect(find.byKey(ValueKey(key)));

  for (final direction in TextDirection.values) {
    for (final (detail, responsive) in [
      (false, true),
      (false, false),
      (true, true),
    ]) {
      for (final likes in ['0', '12', '1.2K']) {
        testWidgets('44×44 for "$likes" (${direction.name}, detail: $detail, '
            'responsive: $responsive)', (tester) async {
          await show(
            tester,
            likes: likes,
            counted: false,
            detail: detail,
            responsive: responsive,
            direction: direction,
          );
          final before = rect(tester, 'post-comments');
          await show(
            tester,
            likes: likes,
            detail: detail,
            responsive: responsive,
            direction: direction,
          );
          // The look and the layout are the same.
          expect(rect(tester, 'post-comments'), before);

          final region = tester.renderObject<RenderTapTargetRegion>(
            find.byType(TapTargetRegion),
          );
          final area = region.tapArea!.shift(region.localToGlobal(Offset.zero));
          expect(area.width, greaterThanOrEqualTo(43.99));
          expect(area.height, greaterThanOrEqualTo(43.99));
          for (final point in [
            area.topLeft + const Offset(1, 1),
            area.topRight + const Offset(-1, 1),
            area.bottomLeft + const Offset(1, -1),
            area.bottomRight + const Offset(-1, -1),
            area.center,
          ]) {
            taps.clear();
            await tester.tapAt(point);
            await tester.pump();
            expect(taps, ['likers'], reason: '$point in $area');
          }

          // The neighbours keep their icons.
          for (final (key, name) in [
            ('post-like', 'like'),
            ('post-comments', 'comments'),
          ]) {
            taps.clear();
            await tester.tap(find.byKey(ValueKey(key)));
            await tester.pump();
            expect(taps, [name]);
          }
          final comments = rect(tester, 'post-comments');
          final overlap = area.intersect(comments).width;
          expect(overlap, lessThan(12), reason: '8 of padding, then the icon');
        });
      }
    }
  }
}
