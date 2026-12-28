import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart' hide RefreshCallback;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/app_loaders.dart';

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

  final top = find.byKey(AppRefreshIndicator.spinnerKey);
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
          AppRefreshIndicator(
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
        AppRefreshIndicator(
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
      AppRefreshIndicator(
        onRefresh: () async {},
        refreshing: refreshing,
        topOffset: 60,
        label: 'Loading posts',
        child: ListView(children: const [SizedBox(height: 2000)]),
      ),
    );
    await tester.pumpWidget(page(refreshing: true));
    expect(tester.getTopLeft(top).dy, 60);
    expect(topSpinner(tester).label, 'Loading posts');
    await tester.pumpWidget(page(refreshing: false));
    expect(top, findsNothing);
  });

  test('every pull to refresh is the shared one', () {
    final raw = RegExp(r'\bRefreshIndicator(\.\w+)?\(');
    expect([
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.endsWith('core/widgets/app_loaders.dart') &&
            raw.hasMatch(file.readAsStringSync()))
          file.path,
    ], isEmpty);
  });
}
