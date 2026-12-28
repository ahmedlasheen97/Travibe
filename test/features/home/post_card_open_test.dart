import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/action_icon_button.dart';
import 'package:travibe/core/widgets/post_card.dart';

void main() {
  late Map<String, int> taps;
  setUp(() => taps = {});
  VoidCallback count(String name) =>
      () => taps[name] = (taps[name] ?? 0) + 1;

  Future<void> show(
    WidgetTester tester, {
    bool responsive = false,
    bool detail = false,
    String comments = '1.2K',
    Object? authorId,
    List<String>? images,
    String text = 'Bali was everything I needed.',
    bool disabled = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PostCard(
                postId: '10',
                responsive: responsive,
                detailPresentation: detail,
                name: 'Ahmed Adel',
                avatar: null,
                time: '20min',
                text: text,
                image: images == null ? 'assets/missing.png' : null,
                images: images,
                likes: '123',
                comments: comments,
                authorId: authorId,
                showFollowButton: true,
                // Disabled: every handler null or pending.
                isFollowPending: disabled,
                isLikePending: disabled,
                isSavePending: disabled,
                onFollowTap: disabled ? null : count('follow'),
                onLikeTap: disabled ? null : count('like'),
                onLikesCountTap: disabled ? null : count('likers'),
                onCommentsTap: disabled ? null : count('comments'),
                onShareTap: disabled ? null : count('share'),
                onSaveTap: count('save'),
                onMoreTap: disabled ? null : count('more'),
                onOpen: count('open'),
                onImageTap: (index) => count('image$index')(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final responsive in [false, true]) {
    testWidgets('text and empty space open the post; the image opens the '
        'viewer (responsive: $responsive)', (tester) async {
      await show(tester, responsive: responsive);
      await tester.tap(find.text('Bali was everything I needed.'));
      await tester.tap(find.byType(Image));
      final card = find.byKey(const ValueKey('post-open'));
      await tester.tapAt(tester.getTopRight(card) + const Offset(-4, 4));
      await tester.pump();
      expect(taps, {'open': 2, 'image0': 1});
    });

    testWidgets('buttons keep their own actions (responsive: $responsive)', (
      tester,
    ) async {
      await show(tester, responsive: responsive);
      await tester.tap(find.byKey(const ValueKey('post-like')));
      await tester.tap(find.byKey(const ValueKey('post-likes-count')));
      await tester.tap(find.text('1.2K'));
      await tester.tap(find.byKey(const ValueKey('post-share')));
      await tester.tap(find.byKey(const ValueKey('post-save')));
      await tester.tap(find.text('Follow'));
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pump();
      expect(taps, {
        'like': 1,
        'likers': 1,
        'comments': 1,
        'share': 1,
        'save': 1,
        'follow': 1,
        'more': 1,
      });
    });
  }

  testWidgets('like count opens likers without toggling the like', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.text('123'));
    await tester.pump();
    expect(taps, {'likers': 1});
  });

  for (final responsive in [false, true]) {
    testWidgets('like pill matches the comment and share pills '
        '(responsive: $responsive)', (tester) async {
      // Same count text, so the like and comment pills must be identical.
      await show(tester, responsive: responsive, comments: '123');
      final like = tester.getSize(find.byKey(const ValueKey('post-like-pill')));
      final comment = tester.getSize(
        find.byWidgetPredicate(
          (w) => w is ActionIconButton && w.iconPath.endsWith('message.svg'),
        ),
      );
      final share = tester.getSize(find.byKey(const ValueKey('post-share')));
      expect(like, comment);
      expect(like.height, share.height);
      expect(find.text('123 Likes'), findsNothing);
      // Two tap areas inside the pill, together exactly its size.
      final heart = tester.getSize(find.byKey(const ValueKey('post-like')));
      final count = tester.getSize(
        find.byKey(const ValueKey('post-likes-count')),
      );
      expect(heart.width + count.width + 2, like.width);
    });
  }

  testWidgets('share uses icons/send.svg; save has the same border', (tester) async {
    await show(tester, responsive: true);
    final share = tester.widget<ActionIconButton>(
      find.byKey(const ValueKey('post-share')),
    );
    expect(share.iconPath, 'assets/images/icons/send.svg');
    final save = tester.widget<ActionIconButton>(
      find.byKey(const ValueKey('post-save')),
    );
    expect(save.bordered, isTrue);
    expect(
      tester.getSize(find.byKey(const ValueKey('post-save'))),
      tester.getSize(find.byKey(const ValueKey('post-share'))),
    );
    expect(save.iconPath, 'assets/images/interactions/archive.svg');
  });

  testWidgets('the Post screen keeps save bare, like its other actions', (
    tester,
  ) async {
    await show(tester, responsive: true, detail: true);
    for (final key in ['post-save', 'post-share', 'post-comments']) {
      expect(
        tester.widget<ActionIconButton>(find.byKey(ValueKey(key))).bordered,
        isFalse,
      );
    }
  });

  testWidgets('only the author text is a profile link; the rest of the '
      'header opens the post', (tester) async {
    await show(tester, responsive: true, authorId: 5);
    final link = find.ancestor(
      of: find.byKey(const ValueKey('post-author-text')),
      matching: find.byType(InkWell),
    );
    final text = tester.getRect(find.byKey(const ValueKey('post-author-text')));
    expect(tester.getRect(link.first), text);
    // Empty space right of the name, left of ⋮.
    final follow = tester.getRect(find.byIcon(Icons.more_vert));
    await tester.tapAt(Offset((text.right + follow.left) / 2, text.center.dy));
    await tester.pump();
    expect(taps, {'open': 1});
  });

  testWidgets('swiping the carousel opens nothing; tapping opens the viewer '
      'at the shown image', (tester) async {
    await show(tester, images: ['assets/a.png', 'assets/b.png']);
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(taps, isEmpty);
    await tester.tap(find.byType(PageView));
    await tester.pump();
    expect(taps, {'image1': 1});
  });

  testWidgets('detail presentation reads "N Likes"', (tester) async {
    await show(tester, responsive: true, detail: true);
    expect(find.text('123 Likes'), findsOneWidget);
  });

  for (final responsive in [false, true]) {
    testWidgets('disabled or pending buttons never open the post '
        '(responsive: $responsive)', (tester) async {
      await show(tester, responsive: responsive, disabled: true);
      await tester.tap(find.byKey(const ValueKey('post-more')));
      await tester.tap(find.byKey(const ValueKey('post-like')));
      await tester.tap(find.text('123'));
      await tester.tap(find.byKey(const ValueKey('post-comments')));
      await tester.tap(find.byKey(const ValueKey('post-share')));
      await tester.tap(find.byKey(const ValueKey('post-save')));
      await tester.tap(find.text('Updating…'));
      await tester.pump();
      expect(taps, isEmpty);
    });
  }

  testWidgets('avatar and name without a valid author never open the post', (
    tester,
  ) async {
    await show(tester, authorId: 'not-a-user');
    await tester.tap(find.byKey(const ValueKey('post-author-avatar')));
    await tester.tap(find.text('Ahmed Adel'));
    await tester.pump();
    expect(taps, isEmpty);
  });

  for (final responsive in [false, true]) {
    testWidgets('a long caption collapses to three lines with a visible '
        '"read more..." that expands in place (responsive: $responsive)', (
      tester,
    ) async {
      final long = List.filled(12, 'Bali was everything I needed.').join(' ');
      await show(tester, responsive: responsive, text: long);
      final caption = find.byKey(const ValueKey('home-caption-text'));
      RenderParagraph paragraph() =>
          tester.renderObject<RenderParagraph>(caption);
      String plain() =>
          paragraph().text.toPlainText(includeSemanticsLabels: false);
      Future<void> tapLink(String link) async {
        final start = plain().lastIndexOf(link);
        expect(start, greaterThanOrEqualTo(0), reason: link);
        final box = paragraph().getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + link.length),
        );
        await tester.tapAt(paragraph().localToGlobal(box.last.toRect().center));
        await tester.pump();
      }

      // Collapsed: three lines, link visible (not cut off by an ellipsis).
      expect(tester.widget<Text>(caption).maxLines, 3);
      expect(plain(), endsWith('read more...'));
      expect(paragraph().didExceedMaxLines, isFalse);

      await tapLink('read more...');
      expect(taps, isEmpty);
      expect(plain(), '$long show less');

      await tapLink('show less');
      expect(taps, isEmpty);
      expect(plain(), endsWith('read more...'));

      // The rest of the caption still opens the post.
      await tester.tapAt(tester.getTopLeft(caption) + const Offset(4, 4));
      await tester.pump();
      expect(taps, {'open': 1});
    });
  }

  testWidgets('a short caption has no "read more..."', (tester) async {
    await show(tester);
    final caption = find.byKey(const ValueKey('home-caption-text'));
    final paragraph = tester.renderObject<RenderParagraph>(caption);
    expect(
      paragraph.text.toPlainText(includeSemanticsLabels: false),
      'Bali was everything I needed.',
    );
  });
}
