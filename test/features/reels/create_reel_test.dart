import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/permissions/app_permission.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/features/reels/data/reel_camera.dart';
import 'package:travibe/features/reels/data/reel_limits.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/data/reel_video_check.dart';
import 'package:travibe/features/reels/screens/new_reel_screen.dart';
import 'package:travibe/features/reels/screens/reel_camera_screen.dart';
import 'package:travibe/features/reels/screens/reel_preview_screen.dart';
import 'package:travibe/l10n/app_localizations.dart';
import 'fixtures.dart';

class FakeCamera extends ReelCamera {
  bool opened = false, recording = false;
  int opens = 0, stops = 0;
  AppPermission? denied;

  @override
  bool get isOpen => opened;
  @override
  bool get canSwitch => true;
  @override
  Future<void> open() async {
    opens++;
    if (denied != null) throw ReelCameraError(denied);
    opened = true;
  }

  @override
  Future<void> switchCamera() async {}
  @override
  Widget preview() => const SizedBox(key: ValueKey('camera-preview'));
  @override
  Future<void> startRecording() async => recording = true;
  @override
  Future<String> stopRecording() async {
    stops++;
    recording = false;
    return '/tmp/recorded.mp4';
  }

  @override
  Future<void> close() async => opened = recording = false;
}

class FakeCheck extends ReelVideoCheck {
  FakeCheck();
  String? reject;
  final checked = <String>[];
  @override
  Future<ReelDraft> call(String path, ReelLimits limits) async {
    checked.add(path);
    if (reject case final message?) throw ReelVideoRejected(message);
    return ReelDraft(
      path: path,
      filename: 'reel.mp4',
      contentType: 'video/mp4',
      size: 10,
    );
  }
}

void main() {
  late FakeCamera camera;
  late FakeCheck check;
  late FakeReelsRepo repo;
  late FakeVideoPlatform platform;
  String? picked;
  Object? result;

  setUp(() async {
    await signIn();
    platform = FakeVideoPlatform.install();
    camera = FakeCamera();
    check = FakeCheck();
    repo = FakeReelsRepo();
    picked = '/tmp/picked.mp4';
    result = null;
  });
  tearDown(PreferencesManager().clearSession);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    bool canRecord = true,
    Locale locale = const Locale('en'),
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await Navigator.of(context).push(
                MaterialPageRoute<ReelDraft>(
                  builder: (_) => ReelCameraScreen(
                    repo: repo,
                    camera: camera,
                    check: check,
                    canRecord: canRecord,
                    pickVideo: () async => picked,
                  ),
                ),
              ),
              child: const Text('Create'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Create'));
    await settle(tester);
  }

  final record = find.byKey(const ValueKey('reel-record'));
  final gallery = find.byKey(const ValueKey('reel-gallery'));

  testWidgets('record, preview, caption, share', (tester) async {
    await open(tester);
    await tester.tap(record);
    await tester.pump();
    expect(camera.recording, isTrue);
    expect(find.byKey(const ValueKey('reel-record-time')), findsOneWidget);
    await tester.tap(record);
    await settle(tester);
    expect(check.checked, ['/tmp/recorded.mp4']);
    expect(find.byType(ReelPreviewScreen), findsOneWidget);
    expect(camera.opened, isFalse, reason: 'released behind the preview');
    expect(find.text('Add sound'), findsNothing);

    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.byType(NewReelScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.enterText(
      find.byKey(const ValueKey('reel-caption')),
      ' My trip ',
    );
    // Going back keeps the caption.
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.tap(find.text('Share Now'));
    await settle(tester);
    expect((result! as ReelDraft).caption, 'My trip');
    expect(find.text('Create'), findsOneWidget);
    expect(platform.alive, isEmpty);
  });

  testWidgets('a rejected video says why and stays on the camera', (
    tester,
  ) async {
    check.reject = 'Too long';
    await open(tester);
    await tester.tap(gallery);
    await settle(tester);
    expect(find.text('Too long'), findsOneWidget);
    expect(find.byType(ReelPreviewScreen), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('closing the gallery changes nothing', (tester) async {
    picked = null;
    await open(tester);
    await tester.tap(gallery);
    await settle(tester);
    expect(check.checked, isEmpty);
    expect(camera.opened, isTrue);
  });

  testWidgets('a denied camera explains Settings once; gallery still works', (
    tester,
  ) async {
    camera.denied = AppPermission.camera;
    await open(tester);
    expect(find.text('Open Settings'), findsOneWidget);
    await tester.tap(find.text('Not Now'));
    await settle(tester);
    await tester.tap(gallery);
    await settle(tester);
    expect(find.byType(ReelPreviewScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(camera.opens, greaterThan(1));
    expect(find.text('Open Settings'), findsNothing);
  });

  testWidgets('during a call only the gallery is offered', (tester) async {
    await open(tester, canRecord: false);
    expect(camera.opens, 0);
    expect(find.textContaining("camera isn't available"), findsOneWidget);
  });

  testWidgets('the background drops an unfinished recording', (tester) async {
    await open(tester);
    await tester.tap(record);
    await tester.pump();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(camera.opened, isFalse);
    expect(camera.stops, 0);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(camera.opened, isTrue);
    expect(find.byKey(const ValueKey('reel-record-time')), findsNothing);
  });

  testWidgets('Arabic fits a narrow phone', (tester) async {
    await open(tester, locale: const Locale('ar'), size: const Size(320, 568));
    await tester.tap(gallery);
    await settle(tester);
    await tester.tap(find.text('التالي'));
    await settle(tester);
    expect(find.text('ريل جديد'), findsOneWidget);
    expect(find.text('اكتب وصفًا...'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
