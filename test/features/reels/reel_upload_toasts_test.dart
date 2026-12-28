import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/navigation/bottom_nav_visibility.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/widgets/reel_upload_toasts.dart';
import 'package:travibe/l10n/app_localizations.dart';
import 'fixtures.dart';

void main() {
  const processing =
      "Your reel is processing. It will be published when it's ready.";
  const live = 'Your reel is live';
  late TravibeToastController toasts;
  late ReelUploadToasts reels;
  late BottomNavVisibility nav;
  late List<String> checks, retries;

  setUp(() async {
    await signIn();
    checks = [];
    retries = [];
    nav = BottomNavVisibility();
    toasts = TravibeToastController();
    reels = ReelUploadToasts(
      toasts: toasts,
      onCheck: checks.add,
      onRetry: (job) => retries.add(job.id),
      onContinue: (_) {},
      onDiscard: (_) {},
    );
  });

  ReelUploadState jobs(Map<String, ReelJobPhase> phases) => ReelUploadState(
    jobs: [
      for (final MapEntry(key: id, value: phase) in phases.entries)
        ReelJobStatus(
          id: id,
          phase: phase,
          progress: phase == ReelJobPhase.uploading ? .5 : 0,
          canRetry: phase == ReelJobPhase.failed,
        ),
    ],
  );

  Future<void> show(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    String language = 'en',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Stack(
              children: [
                TravibeToastHost(
                  controller: toasts,
                  visibility: nav,
                  navHeight: 80,
                  safeBottom: 0,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// An upload that just ended.
  Future<void> uploaded(WidgetTester tester, [String id = 'a']) async {
    reels.update(jobs({id: ReelJobPhase.uploading}));
    reels.update(jobs({id: ReelJobPhase.processing}));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> wait(WidgetTester tester, int seconds) async {
    await tester.pump(Duration(seconds: seconds));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> end(WidgetTester tester) async {
    reels.dispose();
    await tester.pumpWidget(const SizedBox());
    toasts.dispose();
  }

  testWidgets('processing spins for 60 seconds, asking four times', (
    tester,
  ) async {
    await show(tester);
    await uploaded(tester);
    expect(find.text(processing), findsOneWidget);
    expect(find.byType(AppSpinner), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNothing);
    await wait(tester, 9);
    expect(checks, isEmpty);
    await wait(tester, 2);
    expect(checks, ['a']);
    // Each answer is a new state; the toast is not started over.
    reels.update(jobs({'a': ReelJobPhase.processing}));
    await wait(tester, 45);
    expect(checks, hasLength(3));
    expect(find.text(processing), findsOneWidget);
    await wait(tester, 5);
    expect(checks, hasLength(4));
    expect(find.text(processing), findsNothing);
    await wait(tester, 600);
    expect(checks, hasLength(4));

    // It still tells when the reel goes live.
    reels.update(ReelUploadState(published: reel(1), publishedRevision: 1));
    await wait(tester, 0);
    expect(find.text(live), findsOneWidget);
    await wait(tester, 3);
    await end(tester);
  });

  testWidgets('live within the time: the check icon for 3 seconds', (
    tester,
  ) async {
    await show(tester);
    await uploaded(tester);
    await wait(tester, 12);
    reels.update(ReelUploadState(published: reel(1), publishedRevision: 1));
    await wait(tester, 0);
    expect(find.text(processing), findsNothing);
    expect(find.text(live), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await wait(tester, 3);
    expect(find.byType(TravibeToastView), findsNothing);
    await wait(tester, 120);
    expect(checks, hasLength(1));
    await end(tester);
  });

  testWidgets('failed: the failed toast with Retry, which stays', (
    tester,
  ) async {
    await show(tester);
    await uploaded(tester);
    reels.update(jobs({'a': ReelJobPhase.failed}));
    await wait(tester, 90);
    expect(find.text(processing), findsNothing);
    expect(checks, isEmpty);
    await tester.tap(find.text('Retry'));
    expect(retries, ['a']);
    await end(tester);
  });

  for (final (name, offset) in const [
    ('left', Offset(-300, 0)),
    ('right', Offset(300, 0)),
    ('down', Offset(0, 80)),
  ]) {
    testWidgets('swiping $name hides it, and it stops asking', (tester) async {
      await show(tester);
      await uploaded(tester);
      await tester.fling(find.byType(TravibeToastView), offset, 1500);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.text(processing), findsNothing);
      reels.update(jobs({'a': ReelJobPhase.processing}));
      await wait(tester, 90);
      expect(find.text(processing), findsNothing);
      expect(checks, isEmpty);
      await end(tester);
    });
  }

  testWidgets('an uploading or failed toast cannot be swiped away', (
    tester,
  ) async {
    await show(tester);
    for (final phase in [ReelJobPhase.uploading, ReelJobPhase.failed]) {
      reels.update(jobs({'a': phase}));
      await wait(tester, 1);
      await tester.fling(
        find.byType(TravibeToastView),
        const Offset(300, 0),
        1500,
      );
      await wait(tester, 1);
      expect(find.byType(TravibeToastView), findsOneWidget);
    }
    await end(tester);
  });

  testWidgets('two reels: each has its own toast and time', (tester) async {
    await show(tester);
    await uploaded(tester);
    await wait(tester, 30);
    reels.update(
      jobs({'a': ReelJobPhase.processing, 'b': ReelJobPhase.uploading}),
    );
    await wait(tester, 0);
    expect(find.text('Uploading your reel'), findsOneWidget);
    reels.update(
      jobs({'a': ReelJobPhase.processing, 'b': ReelJobPhase.processing}),
    );
    await wait(tester, 35);
    expect(checks.where((id) => id == 'a'), hasLength(4));
    expect(find.text(processing), findsOneWidget); // Of b.
    await wait(tester, 30);
    expect(checks.where((id) => id == 'b'), hasLength(4));
    expect(find.byType(TravibeToastView), findsNothing);
    await end(tester);
  });

  testWidgets('no toast for a reel already processing at the start; signing '
      'out clears it', (tester) async {
    await show(tester);
    reels.update(jobs({'a': ReelJobPhase.processing}));
    await wait(tester, 1);
    expect(find.byType(TravibeToastView), findsNothing);
    await uploaded(tester, 'b');
    expect(find.text(processing), findsOneWidget);
    reels.update(ReelUploadState());
    await wait(tester, 90);
    expect(find.byType(TravibeToastView), findsNothing);
    expect(checks, isEmpty);
    await end(tester);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('the processing text fits a narrow phone ($language)', (
      tester,
    ) async {
      await PreferencesManager().saveLanguage(language);
      addTearDown(() => PreferencesManager().saveLanguage('en'));
      await show(tester, size: const Size(320, 640), language: language);
      await uploaded(tester);
      expect(tester.takeException(), isNull);
      final toast = tester.getRect(find.byType(TravibeToastView));
      final spinner = tester.getCenter(find.byType(AppSpinner));
      expect(spinner.dx < toast.center.dx, language == 'en');
      await end(tester);
    });
  }
}
