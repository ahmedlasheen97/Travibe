import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/directional_text.dart';
import 'package:travibe/core/widgets/home_post_caption.dart';
import 'package:travibe/features/comments/data/comment_model.dart';
import 'package:travibe/features/comments/widgets/comment_row.dart';

const arabic = 'رحلة رائعة';
final longArabic = List.filled(40, 'رحلة رائعة إلى البحر').join(' ');

Future<void> pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        theme: darkTheme,
        // App language is English (ltr), as in the MVP.
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [child],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

RenderParagraph paragraph(WidgetTester tester, Finder text) =>
    tester.renderObject<RenderParagraph>(
      find.descendant(of: text, matching: find.byType(RichText)).first,
    );

/// Right edge of the drawn glyphs, relative to the paragraph's own box.
double glyphRight(RenderParagraph p, String text) => p
    .getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: text.length),
    )
    .map((box) => box.right)
    .reduce((a, b) => a > b ? a : b);

void main() {
  testWidgets('a short Arabic text sits on the right in an English app', (
    tester,
  ) async {
    await pump(tester, const DirectionalText(arabic));
    final p = paragraph(tester, find.byType(DirectionalText));
    expect(p.textDirection, TextDirection.rtl);
    expect(p.size.width, 390 - 32);
    expect(glyphRight(p, arabic), closeTo(p.size.width, 1));
  });

  testWidgets('English text stays ltr', (tester) async {
    await pump(tester, const DirectionalText('Great trip'));
    expect(
      paragraph(tester, find.byType(DirectionalText)).textDirection,
      TextDirection.ltr,
    );
  });

  testWidgets('Arabic caption is rtl, full width, with its "read more" link '
      'in the same paragraph', (tester) async {
    await pump(
      tester,
      HomePostCaption(text: longArabic, style: const TextStyle(fontSize: 14)),
    );
    final caption = find.byKey(const ValueKey('home-caption-text'));
    final p = paragraph(tester, caption);
    expect(p.textDirection, TextDirection.rtl);
    expect(p.size.width, 390 - 32);
    expect(find.textContaining('read more...', findRichText: true), findsOne);
  });

  testWidgets('a short Arabic caption is right-aligned too', (tester) async {
    await pump(
      tester,
      const HomePostCaption(text: arabic, style: TextStyle(fontSize: 14)),
    );
    final p = paragraph(
      tester,
      find.byKey(const ValueKey('home-caption-text')),
    );
    expect(p.textDirection, TextDirection.rtl);
    expect(p.size.width, 390 - 32);
    expect(glyphRight(p, arabic), closeTo(p.size.width, 1));
  });

  testWidgets('comments follow their own language', (tester) async {
    final comment = CommentModel.fromJson({
      'id': 1,
      'post_id': 2,
      'parent_id': null,
      'content': arabic,
      'permissions': {'can_edit': false, 'can_delete': false},
    });
    await pump(
      tester,
      CommentRow(
        comment: comment,
        busy: false,
        expanded: false,
        onReply: null,
        onToggleReplies: () {},
        onEdit: () {},
        onDelete: () {},
      ),
    );
    final text = find.widgetWithText(DirectionalText, arabic);
    expect(paragraph(tester, text).textDirection, TextDirection.rtl);
  });
}
