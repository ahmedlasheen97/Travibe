import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/features/stories/cubit/story_editor_cubit.dart';
import 'package:travibe/features/stories/data/story_editor_draft.dart';
import 'package:travibe/features/stories/data/story_model.dart';
import 'package:travibe/features/stories/screens/story_editor_screen.dart';
import 'package:travibe/features/stories/widgets/story_canvas.dart';

import 'fixtures.dart';

void main() {
  Future<void> show(WidgetTester tester, {StoryEditorDraft? initial}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        StoryEditorScreen(draft: initial ?? draft()),
                  ),
                ),
                child: const Text('Open story editor'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open story editor'));
    await tester.pumpAndSettle();
  }

  StoryEditorDraft current(WidgetTester tester) =>
      tester.widget<StoryCanvas>(find.byType(StoryCanvas)).draft;
  test('a new story is always sent as public', () {
    for (final public in [true, false]) {
      final body = CreateStoryRequest(
        mediaId: 3,
        draft: draft().withAccountIsPublic(public),
      ).toJson();
      expect(body['visibility'], 'public');
    }
  });

  testWidgets('the editor has no audience control', (tester) async {
    await show(tester);
    expect(find.byKey(const ValueKey('story-audience')), findsNothing);
    expect(find.text('Public'), findsNothing);
    expect(find.text('Followers'), findsNothing);
    expect(find.byKey(const ValueKey('story-post')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('editing preserves image bytes, layers, IDs and transforms', () async {
    final original = draft();
    final cubit = StoryEditorCubit(original);
    addTearDown(cubit.close);
    cubit.saveText('Keep this');
    final id = cubit.state.layers.single.id;
    cubit.commitTransform(id, const Offset(.3, .7), 1.8);
    final before = cubit.state.layers.single;
    expect(cubit.state.layers.single, same(before));
    expect(cubit.state.image, same(original.image));
    expect(cubit.state.image.bytes, photoBytes());
    cubit.saveText('Edited', id: id);
    cubit.saveText('Another layer');
    cubit.commitTransform(id, const Offset(.4, .6), 2);
    final text = cubit.state.layers.first as StoryTextLayer;
    expect(text.id, id);
    expect(text.text, 'Edited');
    expect(text.center, const Offset(.4, .6));
    expect(text.scale, 2);
    cubit.removeLayer(id);
    expect(cubit.state.layers.single.id, isNot(id));
    expect(original.layers, isEmpty);
  });

  testWidgets('text and image survive dragging, editing and draw mode', (
    tester,
  ) async {
    await show(tester);
    final image = current(tester).image;
    await tester.tap(find.byKey(const ValueKey('story-text-tool')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('story-text-input')),
      'First text',
    );
    await tester.tap(find.byKey(const ValueKey('story-text-done')));
    await tester.pumpAndSettle();
    final id = current(tester).layers.single.id;
    final layer = find.byKey(ValueKey('story-layer-$id'));
    await tester.drag(layer, const Offset(32, 20));
    await tester.pumpAndSettle();
    final transformed = current(tester).layers.single as StoryTextLayer;
    expect(transformed.center, isNot(const Offset(.5, .5)));
    await tester.tap(layer);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('story-text-input')),
      'Second text',
    );
    await tester.tap(find.byKey(const ValueKey('story-text-done')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('story-draw-tool')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('story-draw-done')));
    await tester.pumpAndSettle();
    expect(current(tester).image, same(image));
    final edited = current(tester).layers.single as StoryTextLayer;
    expect(edited.id, id);
    expect(edited.text, 'Second text');
    expect(edited.center, transformed.center);
    expect(edited.scale, transformed.scale);
    expect(tester.takeException(), isNull);
  });
}
