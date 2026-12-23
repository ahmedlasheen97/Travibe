import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/media/media_gallery_viewer.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/core/widgets/post_card.dart';
import 'package:travibe/features/home/screens/post_screen.dart';

/// Two HTTPS images, so the card shows a carousel and the viewer can swipe.
const testPostImages = [
  'https://media.invalid/post-0.jpg',
  'https://media.invalid/post-1.jpg',
];

/// `media` JSON for a post with [urls].
List<Map<String, dynamic>> postMediaJson([
  List<String> urls = testPostImages,
]) => [
  for (var i = 0; i < urls.length; i++)
    {'id': i + 1, 'url': urls[i], 'mime_type': 'image/jpeg'},
];

/// Swipes [card]'s carousel to its second image, taps it, and checks that the
/// chat media viewer opens on it and that swipe-down closes it again.
///
/// Fails if a carousel swipe opens anything, if the tap opens the post, or if
/// the tap waits for a double tap.
Future<void> expectImageTapOpensChatViewer(
  WidgetTester tester, {
  Finder? card,
}) async {
  final scope = card ?? find.byType(PostCard).first;
  Finder inCard(Finder finder) => find.descendant(of: scope, matching: finder);
  final postScreens = find.byType(PostScreen).evaluate().length;

  await tester.ensureVisible(
    inCard(find.byKey(const ValueKey('post-image-0'))),
  );
  await tester.pumpAndSettle();

  // Nothing between the image and the card may wait for a second tap.
  final image = inCard(find.byKey(const ValueKey('post-image-0')));
  final doubleTaps = find.ancestor(
    of: image,
    matching: find.byWidgetPredicate(
      (w) => w is GestureDetector && w.onDoubleTap != null,
    ),
  );
  expect(doubleTaps, findsNothing, reason: 'a double-tap handler delays taps');

  await tester.fling(
    inCard(find.byType(PageView)),
    const Offset(-300, 0),
    1000,
  );
  await tester.pumpAndSettle();
  expect(find.byType(MediaGalleryViewer), findsNothing, reason: 'swipe');

  await tester.tap(inCard(find.byKey(const ValueKey('post-image-1'))));
  await tester.pump();
  // Pushed on the first frame, so no double-tap timeout came first. That
  // frame builds the route offstage so the Hero can measure it.
  expect(find.byType(MediaGalleryViewer, skipOffstage: false), findsOneWidget);
  await tester.pumpAndSettle();

  expect(find.byType(PostScreen).evaluate().length, postScreens);
  final viewer = find.byType(MediaGalleryViewer);
  Finder inViewer(Finder finder) =>
      find.descendant(of: viewer, matching: finder);
  final scaffold = tester.widget<Scaffold>(inViewer(find.byType(Scaffold)));
  expect(scaffold.backgroundColor, Colors.black);
  expect(inViewer(find.text('Media')), findsOneWidget);
  expect(inViewer(find.byType(BackButtonWidget)), findsOneWidget);
  expect(inViewer(find.byIcon(Icons.download_rounded)), findsOneWidget);
  expect(inViewer(find.byType(InteractiveViewer)), findsOneWidget);
  final pages = find.byKey(const ValueKey('media-gallery-pages'));
  expect(tester.widget<PageView>(pages).controller!.page, 1);
  expect(
    inViewer(find.byKey(const ValueKey('media-thumbnail-0'))),
    findsOneWidget,
  );

  await tester.drag(pages, const Offset(0, 300));
  await tester.pumpAndSettle();
  expect(find.byType(MediaGalleryViewer), findsNothing);
}
