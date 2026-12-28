import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart' hide RefreshCallback;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/app_refresh_scroll_view.dart';
import 'package:travibe/features/chats/widgets/chat_pull_to_refresh.dart';

void main() {
  Widget app(Widget child) => ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, _) => MaterialApp(
      theme: darkTheme,
      home: Scaffold(body: Center(child: child)),
    ),
  );

  Color? materialColor(WidgetTester tester, Type type) {
    final element = tester.element(find.byType(type));
    final widget = element.widget as ProgressIndicator;
    return widget.color ?? ProgressIndicatorTheme.of(element).color;
  }

  testWidgets('theme makes Circular and Linear indicators white', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 100, child: LinearProgressIndicator()),
          ],
        ),
      ),
    );
    expect(
      materialColor(tester, CircularProgressIndicator),
      DarkColors.whiteColor,
    );
    expect(
      materialColor(tester, LinearProgressIndicator),
      DarkColors.whiteColor,
    );
    expect(darkTheme.primaryColor, DarkColors.primaryColor);
  });

  for (final (large, radius) in [(false, 10.0), (true, 15.0)]) {
    testWidgets('AppSpinner is white with radius $radius', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(AppSpinner(large: large)));
      final spinner = tester.widget<CupertinoActivityIndicator>(
        find.byType(CupertinoActivityIndicator),
      );
      expect(spinner.color, DarkColors.whiteColor);
      expect(spinner.radius, radius);
      expect(spinner.animating, isTrue);
      expect(tester.getSize(find.byType(AppSpinner)), Size.square(radius * 2));
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      semantics.dispose();
    });
  }

  testWidgets('AppSpinner has its own label and follows reduced motion', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: AppSpinner(label: 'Saving'),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Saving'), findsOneWidget);
    expect(
      tester
          .widget<CupertinoActivityIndicator>(
            find.byType(CupertinoActivityIndicator),
          )
          .animating,
      isFalse,
    );
    semantics.dispose();
  });

  testWidgets('AppSpinner fills in with a pull', (tester) async {
    await tester.pumpWidget(app(const AppSpinner(progress: .4)));
    expect(
      tester
          .widget<CupertinoActivityIndicator>(
            find.byType(CupertinoActivityIndicator),
          )
          .progress,
      .4,
    );
  });

  test('the app has no other spinner', () {
    // Determinate rings, not loading spinners.
    const determinate = {
      'lib/core/widgets/upload_progress_ring.dart',
      'lib/features/chats/widgets/chat_pending_media_bubble.dart',
      'lib/features/reels/screens/reel_camera_screen.dart',
    };
    final raw = RegExp(
      r'\b(CircularProgressIndicator|CupertinoActivityIndicator)\b',
    );
    expect([
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.endsWith('core/widgets/app_loaders.dart') &&
            !determinate.contains(file.path) &&
            raw.hasMatch(file.readAsStringSync()))
          file.path,
    ], isEmpty);
  });

  final top = find.byKey(appRefreshSpinnerKey);
  AppSpinner topSpinner(WidgetTester tester) => tester.widget<AppSpinner>(top);

  for (final (name, physics) in const [
    ('clamping', ClampingScrollPhysics()),
    ('bouncing', BouncingScrollPhysics()),
  ]) {
    testWidgets('a pull fills the top spinner, then it spins ($name)', (
      tester,
    ) async {
      final gate = Completer<void>();
      var refreshes = 0;
      await tester.pumpWidget(
        app(
          FloatingRefreshIndicator(
            onRefresh: () {
              refreshes++;
              return gate.future;
            },
            child: ListView(
              physics: AlwaysScrollableScrollPhysics(parent: physics),
              children: const [SizedBox(height: 100, child: Text('first'))],
            ),
          ),
        ),
      );
      expect(top, findsNothing);
      final drag = await tester.startGesture(const Offset(400, 100));
      await drag.moveBy(const Offset(0, 40));
      await drag.moveBy(const Offset(0, 40));
      await tester.pump();
      final early = topSpinner(tester).progress!;
      expect(early, inExclusiveRange(0, 1));
      await drag.moveBy(const Offset(0, 40));
      await tester.pump();
      expect(topSpinner(tester).progress, greaterThan(early));
      await drag.moveBy(const Offset(0, 350));
      await tester.pump();
      expect(topSpinner(tester).progress, 1);
      expect(refreshes, 0);

      await drag.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(refreshes, 1);
      expect(topSpinner(tester).progress, isNull);
      expect(topSpinner(tester).large, isTrue);
      expect(tester.getRect(top), const Rect.fromLTWH(385, 0, 30, 30));
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      expect(tester.getTopLeft(find.text('first')).dy, 0); // No gap.

      gate.complete();
      await tester.pumpAndSettle();
      expect(top, findsNothing);
      expect(refreshes, 1);
    });
  }

  testWidgets('a short pull refreshes nothing', (tester) async {
    var refreshes = 0;
    await tester.pumpWidget(
      app(
        FloatingRefreshIndicator(
          onRefresh: () async => refreshes++,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [SizedBox(height: 100)],
          ),
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(refreshes, 0);
    expect(top, findsNothing);
  });

  testWidgets('the screen can spin it without a pull, below its header', (
    tester,
  ) async {
    Widget page({required bool refreshing}) => app(
      FloatingRefreshIndicator(
        onRefresh: () async {},
        refreshing: refreshing,
        topOffset: 60,
        child: ListView(children: const [SizedBox(height: 2000)]),
      ),
    );
    await tester.pumpWidget(page(refreshing: true));
    expect(tester.getTopLeft(top).dy, 60);
    await tester.pumpWidget(page(refreshing: false));
    expect(top, findsNothing);
  });

  group('AppRefreshScrollView', () {
    Widget list({
      Future<void> Function()? onRefresh,
      bool refreshing = false,
      Listenable? retap,
      double height = 100,
    }) => app(
      AppRefreshScrollView(
        onRefresh: onRefresh ?? () async {},
        refreshing: refreshing,
        retap: retap,
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(height: height, child: const Text('first')),
          ),
        ],
      ),
    );
    double first(WidgetTester tester) =>
        tester.getTopLeft(find.text('first')).dy;
    Future<void> frames(WidgetTester tester) async {
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    testWidgets('a pull slides the list down until the refresh ends', (
      tester,
    ) async {
      final gate = Completer<void>();
      var refreshes = 0;
      await tester.pumpWidget(
        list(
          onRefresh: () {
            refreshes++;
            return gate.future;
          },
        ),
      );
      final drag = await tester.startGesture(const Offset(400, 100));
      await drag.moveBy(const Offset(0, 40));
      await drag.moveBy(const Offset(0, 60));
      await tester.pump();
      expect(topSpinner(tester).progress, inExclusiveRange(0, 1));
      expect(first(tester), greaterThan(20));
      expect(refreshes, 0);
      for (var i = 0; i < 6; i++) {
        await drag.moveBy(const Offset(0, 60));
        await tester.pump();
      }
      expect(refreshes, 1); // Before the finger lifts.
      expect(topSpinner(tester).progress, isNull);
      await drag.up();
      await frames(tester);
      expect(first(tester), closeTo(60, .5));
      expect(topSpinner(tester).large, isTrue);
      expect(tester.getCenter(top).dy, closeTo(30, .5));
      gate.complete();
      await tester.pumpAndSettle();
      expect(top, findsNothing);
      expect(first(tester), 0);
      expect(refreshes, 1);
    });

    testWidgets('a short pull refreshes nothing', (tester) async {
      var refreshes = 0;
      await tester.pumpWidget(list(onRefresh: () async => refreshes++));
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 60));
      await tester.pumpAndSettle();
      expect(refreshes, 0);
      expect(first(tester), 0);
    });

    testWidgets('a refresh without a pull opens and closes the same gap', (
      tester,
    ) async {
      await tester.pumpWidget(list());
      await tester.pumpWidget(list(refreshing: true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(first(tester), inExclusiveRange(0, 60));
      await frames(tester);
      expect(first(tester), 60);
      expect(tester.getCenter(top).dy, 30);
      await tester.pumpWidget(list());
      await tester.pumpAndSettle();
      expect(first(tester), 0);
      expect(top, findsNothing);
      // And a pull works again.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 60));
      await tester.pump();
      expect(top, findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('scrolled down, the gap does not move what is being read; '
        'a re-tap scrolls to it', (tester) async {
      final retap = ValueNotifier(0);
      addTearDown(retap.dispose);
      Widget page({bool refreshing = false}) =>
          list(height: 3000, refreshing: refreshing, retap: retap);
      await tester.pumpWidget(page());
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -320));
      await tester.pumpAndSettle();
      final before = first(tester);
      expect(before, lessThan(-200));
      await tester.pumpWidget(page(refreshing: true));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(first(tester), closeTo(before, .01));
      }
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      expect(first(tester), closeTo(before, .01));

      retap.value++;
      await tester.pumpWidget(page(refreshing: true));
      await frames(tester);
      expect(first(tester), 60);
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      expect(first(tester), 0);
    });
  });

  for (final (name, count) in const [('long', 40), ('short', 2)]) {
    testWidgets('a conversation slides down the same way ($name)', (
      tester,
    ) async {
      final gate = Completer<void>();
      var refreshes = 0;
      await tester.pumpWidget(
        app(
          ChatPullToRefresh(
            onRefresh: () {
              refreshes++;
              return gate.future;
            },
            builder: (_, gap) => Align(
              alignment: Alignment.topCenter,
              child: ListView.builder(
                shrinkWrap: true,
                reverse: true,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: count + 1,
                itemBuilder: (_, i) => i == count
                    ? gap
                    : SizedBox(height: 50, child: Text('message $i')),
              ),
            ),
          ),
        ),
      );
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final oldest = find.text('message ${count - 1}');
      double y() => tester.getTopLeft(oldest).dy;
      expect(y(), 0);
      Future<void> pull(int steps, {double by = 50}) async {
        final drag = await tester.startGesture(const Offset(400, 40));
        for (var i = 0; i < steps; i++) {
          await drag.moveBy(Offset(0, by));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await drag.up();
      }

      await pull(1, by: 30);
      await tester.pumpAndSettle();
      expect(refreshes, 0);
      await pull(9);
      var last = y();
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect((y() - last).abs(), lessThan(40), reason: 'no jump');
        last = y();
      }
      expect(refreshes, 1);
      expect(y(), closeTo(60, .5));
      expect(top, findsOneWidget);
      expect(tester.getCenter(top).dy, closeTo(30, .5));
      expect(find.byType(AppSpinner), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(y(), closeTo(0, .5));
      expect(find.byType(AppSpinner), findsNothing);
    });
  }

  test('every list slides; only Reels floats', () {
    Iterable<String> users(RegExp raw) => [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            raw.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(users(RegExp(r'\bRefreshIndicator(\.\w+)?\(')), [
      'lib/core/widgets/app_loaders.dart',
    ]);
    expect(users(RegExp(r'\bCupertinoSliverRefreshControl\(')), [
      'lib/core/widgets/app_refresh_scroll_view.dart',
    ]);
    expect(users(RegExp(r'\bFloatingRefreshIndicator\(')).toSet(), {
      'lib/core/widgets/app_loaders.dart',
      'lib/features/reels/widgets/reel_pager.dart',
    });
  });
}
