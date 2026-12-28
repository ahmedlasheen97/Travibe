import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/post_card.dart';
import 'package:travibe/features/home/data/post_model.dart';

Future<Uint8List> _png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(Colors.teal, BlendMode.src);
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  Future<void> show(
    WidgetTester tester, {
    required List<double?> ratios,
    bool responsive = true,
    TextDirection direction = TextDirection.ltr,
  }) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final urls = [
      for (var i = 0; i < ratios.length; i++) 'assets/missing-$i.png',
    ];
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
                  text: '',
                  likes: '1',
                  comments: '1',
                  responsive: responsive,
                  image: urls.length == 1 ? urls.single : null,
                  images: urls.length > 1 ? urls : null,
                  imageRatios: ratios,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double shape(WidgetTester tester, [int index = 0]) {
    final size = tester.getSize(find.byKey(ValueKey('post-image-$index')));
    return size.width / size.height;
  }

  for (final (name, ratio, expected) in [
    ('16:9 keeps its shape', 16 / 9, 16 / 9),
    ('a square keeps its shape', 1.0, 1.0),
    ('4:5 keeps its shape', 4 / 5, 4 / 5),
    ('a panorama is limited to 16:9', 2.22, 16 / 9),
    ('a 9:16 photo is limited to 4:5', 9 / 16, 4 / 5),
  ]) {
    for (final responsive in [true, false]) {
      testWidgets('$name before it loads (responsive: $responsive)', (
        tester,
      ) async {
        await show(tester, ratios: [ratio], responsive: responsive);
        expect(shape(tester), closeTo(expected, .01));
        await tester.pumpAndSettle();
        expect(shape(tester), closeTo(expected, .01));
      });
    }
  }

  for (final direction in TextDirection.values) {
    testWidgets('a carousel keeps the first shape and shows the others whole '
        '(${direction.name})', (tester) async {
      await show(tester, ratios: [1, 16 / 9, 1], direction: direction);
      BoxFit fit(int index) => tester
          .widget<RetryingPostImage>(
            find.descendant(
              of: find.byKey(ValueKey('post-image-$index')),
              matching: find.byType(RetryingPostImage),
            ),
          )
          .fit;
      final height = tester.getSize(find.byType(PageView)).height;
      expect(shape(tester), closeTo(1, .01));
      expect(fit(0), BoxFit.cover);
      final swipe = Offset(direction == TextDirection.ltr ? -300 : 300, 0);
      await tester.fling(find.byType(PageView), swipe, 1000);
      await tester.pumpAndSettle();
      expect(fit(1), BoxFit.contain);
      expect(tester.getSize(find.byType(PageView)).height, height);
      await tester.fling(find.byType(PageView), swipe, 1000);
      await tester.pumpAndSettle();
      expect(fit(2), BoxFit.cover);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an unknown size keeps the old height until it is read', (
    tester,
  ) async {
    await show(tester, ratios: [null], responsive: false);
    expect(
      tester.getSize(find.byKey(const ValueKey('post-image-0'))).height,
      220,
    );
  });

  testWidgets('the size is read from the loaded image', (tester) async {
    final png = (await tester.runAsync(() => _png(40, 50)))!;
    final read = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: RetryingPostImage(
          image: MemoryImage(png),
          height: 100,
          onRatio: read.add,
          errorBuilder: (_) => const SizedBox.shrink(),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    expect(read, [40 / 50]);
  });

  test('aspectRatio needs both sizes', () {
    PostMediaModel media(int? width, int? height) => PostMediaModel(
      id: '1',
      url: '',
      thumbnailUrl: '',
      width: width,
      height: height,
    );
    expect(media(1600, 900).aspectRatio, closeTo(16 / 9, .001));
    expect(media(null, 900).aspectRatio, isNull);
    expect(media(1600, 0).aspectRatio, isNull);
  });
}
