import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/features/stories/data/story_editor_draft.dart';
import 'package:travibe/features/stories/widgets/story_canvas.dart';
import 'package:travibe/features/stories/widgets/story_image_exporter.dart';
import 'package:travibe/features/stories/widgets/story_photo.dart';
import 'package:travibe/features/stories/widgets/story_viewer_canvas.dart';

import 'story_upload_test.dart' show photoDraft, pixelsOf, pngOf, rgbAt;

/// Red left edge, blue right edge, green between.
Future<Uint8List> edgesPng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final w = width.toDouble(), h = height.toDouble(), edge = width / 10;
  Canvas(recorder)
    ..drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF00FF00),
    )
    ..drawRect(
      Rect.fromLTWH(0, 0, edge, h),
      Paint()..color = const Color(0xFFFF0000),
    )
    ..drawRect(
      Rect.fromLTWH(w - edge, 0, edge, h),
      Paint()..color = const Color(0xFF0000FF),
    );
  final image = await recorder.endRecording().toImage(width, height);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

void main() {
  const frame = Size(390, 800);

  Future<void> show(WidgetTester tester, Widget child, Uint8List png) async {
    tester.view.physicalSize = frame;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: child));
    await tester.runAsync(
      () => precacheImage(
        MemoryImage(png),
        tester.element(find.byType(StoryPhoto)),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
  }

  BoxFit? fitOf(WidgetTester tester, String key) =>
      tester.widget<Image>(find.byKey(ValueKey(key))).fit;
  final backdrop = find.byKey(const ValueKey('story-photo-backdrop'));

  for (final (name, width, height, whole) in [
    ('landscape', 300, 200, true),
    ('square', 200, 200, true),
    ('3:4 portrait', 150, 200, false),
    ('9:16 portrait', 90, 160, false),
  ]) {
    testWidgets('editor: $name is ${whole ? 'whole' : 'filled'}', (
      tester,
    ) async {
      final png = (await tester.runAsync(
        () => pngOf(width, height, 0xFF336699),
      ))!;
      await show(
        tester,
        StoryCanvas(
          draft: photoDraft(png, width, height),
          onEditText: (_) {},
          onTransform: (_, _, _) {},
          onDelete: (_) {},
        ),
        png,
      );
      expect(
        fitOf(tester, 'story-background'),
        whole ? BoxFit.contain : BoxFit.cover,
      );
      expect(backdrop, whole ? findsOneWidget : findsNothing);
      if (whole) expect(tester.getSize(backdrop), frame);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (name, width, height, whole) in [
    ('a wide photo is whole', 300, 200, true),
    ('a story from a wider phone keeps its sides', 90, 160, true),
    ('a story of the same shape fills', 195, 400, false),
    ('a story from a taller phone fills', 90, 200, false),
  ]) {
    testWidgets('viewer: $name', (tester) async {
      final png = (await tester.runAsync(
        () => pngOf(width, height, 0xFF336699),
      ))!;
      var ready = 0;
      await show(
        tester,
        StoryViewerCanvas(
          image: MemoryImage(png),
          layers: const [],
          onReady: () => ready++,
          onError: () => fail('the photo is valid'),
        ),
        png,
      );
      expect(
        fitOf(tester, 'story-viewer-photo'),
        whole ? BoxFit.contain : BoxFit.cover,
      );
      expect(backdrop, whole ? findsOneWidget : findsNothing);
      expect(ready, greaterThan(0));
    });
  }

  testWidgets('export: a landscape photo keeps both sides over a blur', (
    tester,
  ) async {
    final out = (await tester.runAsync(() async {
      final png = await edgesPng(1500, 1000);
      return const StoryImageExporter().export(
        photoDraft(png, 1500, 1000),
        frame,
      );
    }))!;
    expect((out.width, out.height), (936, 1920));
    final p = (await tester.runAsync(() => pixelsOf(out.bytes)))!;
    final middle = p.height ~/ 2;
    final (lr, lg, _) = rgbAt(p, 10, middle);
    expect((lr > 200, lg < 80), (true, true));
    final (_, rg, rb) = rgbAt(p, p.width - 10, middle);
    expect((rb > 200, rg < 80), (true, true));
    // The bands above and below are the blurred photo, never black.
    for (final (x, y) in [
      (2, 2),
      (p.width ~/ 2, 2),
      (p.width - 3, p.height - 3),
    ]) {
      final (r, g, b) = rgbAt(p, x, y);
      expect(math.max(r, math.max(g, b)), greaterThan(80), reason: '$x,$y');
    }
  });

  testWidgets('export: a portrait photo is cropped to the frame', (
    tester,
  ) async {
    final out = (await tester.runAsync(() async {
      final png = await edgesPng(1500, 2000);
      return const StoryImageExporter().export(
        photoDraft(png, 1500, 2000),
        frame,
      );
    }))!;
    final p = (await tester.runAsync(() => pixelsOf(out.bytes)))!;
    final (r, g, _) = rgbAt(p, 5, p.height ~/ 2);
    expect((r < 80, g > 200), (true, true));
  });

  testWidgets('export: drawings keep their place over a wide photo', (
    tester,
  ) async {
    final out = (await tester.runAsync(() async {
      final png = await pngOf(1500, 1000, 0xFF000000);
      return const StoryImageExporter().export(
        photoDraft(png, 1500, 1000).withStrokes([
          StoryStroke(
            points: const [Offset(.1, .1), Offset(.9, .1)],
            colorArgb: 0xFFFF0000,
            width: .05,
          ),
        ]),
        frame,
      );
    }))!;
    final p = (await tester.runAsync(() => pixelsOf(out.bytes)))!;
    expect(rgbAt(p, p.width ~/ 2, p.height ~/ 10).$1, greaterThan(200));
    expect(rgbAt(p, p.width ~/ 2, p.height ~/ 2).$1, lessThan(40));
  });
}
