import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/media/media_gallery_viewer.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/post_card.dart';
import 'package:travibe/features/chats/data/chat_image_saver.dart';
import 'package:travibe/features/chats/widgets/chat_video_message.dart';

final urls = [for (var i = 0; i < 3; i++) 'https://media.invalid/photo-$i.jpg'];

Future<void> signIn() async {
  SharedPreferences.setMockInitialValues({});
  await PreferencesManager().init();
  await PreferencesManager().saveToken('gallery-viewer');
}

Widget app(Widget home) => ScreenUtilInit(
  designSize: const Size(390, 844),
  builder: (_, _) => MaterialApp(theme: darkTheme, home: home),
);

void size(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

double? page(WidgetTester tester) => tester
    .widget<PageView>(find.byKey(const ValueKey('media-gallery-pages')))
    .controller!
    .page;

/// A Home stand-in that pushes the viewer, so pops can be observed.
Future<void> openViewer(WidgetTester tester, {int index = 0}) async {
  size(tester);
  await tester.pumpWidget(
    app(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => MediaGalleryViewer(
                  initialIndex: index,
                  createSaver: ChatImageSaver.new,
                  items: [
                    for (var i = 0; i < urls.length; i++)
                      GalleryItem(url: Uri.parse(urls[i]), heroTag: 'tag-$i'),
                  ],
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(signIn);
  tearDown(() => PreferencesManager().clear());

  testWidgets('opens at the tapped image and swipes between all of them', (
    tester,
  ) async {
    await openViewer(tester, index: 1);
    expect(page(tester), 1);
    expect(find.byKey(const ValueKey('media-thumbnail-2')), findsOneWidget);
    await tester.fling(
      find.byKey(const ValueKey('media-gallery-pages')),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(page(tester), 2);
  });

  testWidgets('each image is a Hero with its tag', (tester) async {
    await openViewer(tester, index: 1);
    final hero = tester.widget<Hero>(find.byType(Hero));
    expect(hero.tag, 'tag-1');
  });

  testWidgets('swipe down closes; not while zoomed', (tester) async {
    await openViewer(tester);
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    viewer.transformationController!.value = Matrix4.diagonal3Values(2, 2, 1);
    await tester.pump();
    await tester.drag(
      find.byKey(const ValueKey('media-gallery-pages')),
      const Offset(0, 300),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MediaGalleryViewer), findsOneWidget);

    viewer.transformationController!.value = Matrix4.identity();
    await tester.pump();
    await tester.drag(
      find.byKey(const ValueKey('media-gallery-pages')),
      const Offset(0, 300),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MediaGalleryViewer), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('tapping a post image opens the shared viewer at that image, '
      'with the same Hero tag', (tester) async {
    size(tester);
    var opened = 0;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: SingleChildScrollView(
            child: PostCard(
              postId: '5',
              name: 'Author',
              avatar: null,
              time: 'now',
              text: '',
              likes: '0',
              comments: '0',
              images: urls,
              onOpen: () => opened++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    final cardHero = tester.widget<Hero>(
      find.descendant(
        of: find.byKey(const ValueKey('post-image-1')),
        matching: find.byType(Hero),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('post-image-1')));
    await tester.pumpAndSettle();
    expect(opened, 0);
    expect(find.byType(MediaGalleryViewer), findsOneWidget);
    expect(page(tester), 1);
    final viewerHero = tester.widget<Hero>(
      find.descendant(
        of: find.byType(MediaGalleryViewer),
        matching: find.byType(Hero),
      ),
    );
    expect(viewerHero.tag, cardHero.tag);
  });

  testWidgets('the same post in two cards never shares a Hero tag', (
    tester,
  ) async {
    size(tester);
    Widget card() => PostCard(
      postId: '5',
      name: 'Author',
      avatar: null,
      time: 'now',
      text: '',
      likes: '0',
      comments: '0',
      image: urls.first,
    );
    await tester.pumpWidget(
      app(Scaffold(body: ListView(children: [card(), card()]))),
    );
    await tester.pumpAndSettle();
    final tags = tester
        .widgetList<Hero>(find.byType(Hero))
        .map((hero) => hero.tag)
        .toSet();
    expect(tags, hasLength(2));
  });

  testWidgets('a post video plays in chat\'s player, which is removed when '
      'swiping to another item or closing', (tester) async {
    size(tester);
    const video = 'https://media.invalid/clip.mp4';
    await tester.pumpWidget(
      app(
        Scaffold(
          body: SingleChildScrollView(
            child: PostCard(
              postId: '6',
              name: 'Author',
              avatar: null,
              time: 'now',
              text: '',
              likes: '0',
              comments: '0',
              images: [urls[0], urls[1]], // urls[1]: the video's thumbnail
              videoUrls: const [null, video],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Finder player() => find.byType(ChatVideoMessage);

    await tester.tap(find.byKey(const ValueKey('post-image-0')));
    await tester.pumpAndSettle();
    expect(page(tester), 0);
    expect(player(), findsNothing);

    final pages = find.byKey(const ValueKey('media-gallery-pages'));
    await tester.fling(pages, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(page(tester), 1);
    expect(tester.widget<ChatVideoMessage>(player()).url, Uri.parse(video));
    // Same play/pause control as chat.
    expect(
      find.descendant(of: player(), matching: find.byType(IconButton)),
      findsWidgets,
    );

    // Swiping away disposes the player, which stops playback.
    await tester.fling(pages, const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(player(), findsNothing);

    await tester.fling(pages, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(player(), findsOneWidget);
    await tester.drag(pages, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.byType(MediaGalleryViewer), findsNothing);
    expect(player(), findsNothing);
  });

  testWidgets('only video thumbnails get the play icon and scrim; tapping '
      'the icon opens the video', (tester) async {
    size(tester);
    await tester.pumpWidget(
      app(
        Scaffold(
          body: SingleChildScrollView(
            child: PostCard(
              postId: '7',
              name: 'Author',
              avatar: null,
              time: 'now',
              text: '',
              likes: '0',
              comments: '0',
              images: [urls[0], urls[1]],
              videoUrls: const [null, 'https://media.invalid/clip.mp4'],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('post-video-play-0')), findsNothing);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    final icon = find.byKey(const ValueKey('post-video-play-1'));
    expect(icon, findsOneWidget);
    expect(
      tester.widget<SvgPicture>(icon).bytesLoader,
      isA<SvgAssetLoader>().having(
        (l) => l.assetName,
        'asset',
        'assets/images/home/video-play.svg',
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('post-image-1')),
        matching: find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == const Color(0x40000000),
        ),
      ),
      findsOneWidget,
    );
    // The icon sits outside the Hero, so only the thumbnail flies.
    expect(find.ancestor(of: icon, matching: find.byType(Hero)), findsNothing);

    // The icon ignores pointers, so the tap lands on the thumbnail.
    await tester.tapAt(tester.getCenter(icon));
    await tester.pumpAndSettle();
    expect(page(tester), 1);
    expect(find.byType(ChatVideoMessage), findsOneWidget);
  });
}
