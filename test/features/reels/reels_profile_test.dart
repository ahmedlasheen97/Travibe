import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/media/media_upload_model.dart';
import 'package:travibe/core/navigation/app_cubits.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/create_post/screens/create_post_screen.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/profile/screens/profile_screen.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/data/reel_job_store.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/screens/reel_pending_screen.dart';
import 'package:travibe/features/reels/screens/reel_viewer_screen.dart';
import 'package:travibe/features/reels/screens/reels_screen.dart';
import 'package:travibe/features/reels/widgets/reel_top_bar.dart';
import 'package:travibe/features/reels/widgets/reel_upload_toast.dart';
import 'package:travibe/l10n/app_localizations.dart';
import 'package:travibe/root.dart';
import '../create_post/create_post_screen_test.dart' show Feeds;
import '../home/home_experience_fixtures.dart' as home;
import '../profile/fixtures.dart' as profile;
import 'fixtures.dart';

/// Stays in one state, chosen by the test.
class FixedUploads extends ReelUploadCubit {
  FixedUploads(FakeReelsRepo repo) : super(repo: repo);
  void show(List<ReelJobStatus> jobs) => emit(ReelUploadState(jobs: jobs));
  final retried = <String>[], continued = <String>[];
  @override
  void retry(String id, {bool? wifiOnly}) => retried.add(id);
  @override
  Future<void> continueOnMobileData(String id) async => continued.add(id);
}

void main() {
  late FakeReelsRepo repo;
  late FakeVideoPlatform platform;
  setUp(() async {
    await signIn();
    platform = FakeVideoPlatform.install();
    repo = FakeReelsRepo(reels: [reel(1)])..mine = [reel(21), reel(22)];
  });
  tearDown(PreferencesManager().clearSession);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> show(
    WidgetTester tester,
    Widget child, {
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
          home: child,
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  ProfileScreen myProfile() => ProfileScreen(
    profileRepo: profile.MemoryProfileRepo(),
    postsRepo: profile.EmptyProfilePostsRepo(),
    reelsRepo: repo,
  );

  testWidgets('Reels loads when opened and plays from the tapped reel', (
    tester,
  ) async {
    await show(tester, myProfile());
    expect(repo.userReads, isEmpty);
    await tester.tap(find.text('Reels'));
    await settle(tester);
    expect(repo.userReads, hasLength(1));
    final tile = find.byKey(const ValueKey('profile-reel-22'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await settle(tester);
    expect(find.byType(ReelViewerScreen), findsOneWidget);
    expect(platform.playing, contains('/22/'));
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(platform.playing, isNull);
    // Back on the grid, without a second request.
    expect(tile, findsOneWidget);
    expect(repo.userReads, hasLength(1));
    await close(tester);
  });

  testWidgets('the grid updates the shared follow state', (tester) async {
    final follow = FollowCubit();
    addTearDown(follow.close);
    follow.acceptReads({
      '9': (following: false, requested: true),
    }, follow.startRead());
    repo.mine = [
      PostModel.fromJson({
        ...reelJson(21, author: 9),
        'user': {'id': 9, 'name': 'Lina', 'follow_status': 'following'},
      }),
    ];
    await show(tester, BlocProvider.value(value: follow, child: myProfile()));
    expect(follow.state.relationOf('9'), FollowRelation.requested);
    await tester.tap(find.text('Reels'));
    await settle(tester);
    expect(follow.state.relationOf('9'), FollowRelation.following);
    expect(repo.userReads, hasLength(1));
    await close(tester);
  });

  testWidgets(
    'my unfinished reels come first; a failed one says why and retries',
    (tester) async {
      final uploads = FixedUploads(repo);
      addTearDown(uploads.close);
      uploads.show(const [
        ReelJobStatus(id: 'a', phase: ReelJobPhase.processing, reelId: '31'),
        ReelJobStatus(id: 'c', phase: ReelJobPhase.uploading, paused: true),
        ReelJobStatus(
          id: 'b',
          phase: ReelJobPhase.failed,
          message: 'Too dark',
          canRetry: true,
          videoPath: '/reels/b.mp4',
          caption: 'Hello',
        ),
      ]);
      // Reel 31 is the upload above; 32 was sent from another phone.
      repo.mine = [pending(31), pending(32), reel(22)];
      await show(
        tester,
        BlocProvider<ReelUploadCubit>.value(value: uploads, child: myProfile()),
      );
      await tester.tap(find.text('Reels'));
      await settle(tester);
      expect(find.byKey(const ValueKey('profile-reel-31')), findsNothing);
      expect(find.byKey(const ValueKey('profile-reel-32')), findsOneWidget);
      expect(find.text('Processing'), findsNWidgets(2));
      expect(find.text('Failed'), findsOneWidget);
      expect(find.text('Waiting for Wi-Fi'), findsOneWidget);

      final failed = find.byKey(const ValueKey('reel-job-b'));
      await tester.ensureVisible(failed);
      await tester.tap(failed);
      await settle(tester);
      expect(find.byType(ReelPendingScreen), findsOneWidget);
      expect(platform.playing, contains('/reels/b.mp4'));
      expect(find.text('Too dark'), findsOneWidget);
      expect(find.text('Hello'), findsOneWidget);
      expect(find.byKey(const ValueKey('reel-like')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('reel-try-again')));
      expect(uploads.retried, ['b']);

      // Published meanwhile: the page closes by itself.
      uploads.show(const []);
      await settle(tester);
      expect(find.byType(ReelPendingScreen), findsNothing);
      await close(tester);
    },
  );

  testWidgets('a reel processing on another phone can only be deleted', (
    tester,
  ) async {
    repo.mine = [pending(32), reel(22)];
    await show(tester, myProfile());
    await tester.tap(find.text('Reels'));
    await settle(tester);
    final tile = find.byKey(const ValueKey('profile-reel-32'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await settle(tester);
    expect(find.byKey(const ValueKey('reel-try-again')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('reel-pending-delete')));
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(repo.deleted, ['32']);
    expect(find.byType(ReelPendingScreen), findsNothing);
    await close(tester);
  });

  testWidgets('swiping my reels skips the unpublished ones', (tester) async {
    repo.mine = [reel(21), pending(32), reel(22)];
    await show(tester, myProfile());
    await tester.tap(find.text('Reels'));
    await settle(tester);
    final tile = find.byKey(const ValueKey('profile-reel-21'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await settle(tester);
    await tester.fling(
      find.byKey(const ValueKey('reel-pages')),
      const Offset(0, -400),
      2000,
    );
    await settle(tester);
    expect(platform.playing, contains('/22/'));
    await close(tester);
  });

  testWidgets('no reels; Arabic tabs fit a narrow phone', (tester) async {
    repo.mine = [];
    await show(
      tester,
      myProfile(),
      locale: const Locale('ar'),
      size: const Size(320, 640),
    );
    await tester.tap(find.text('ريلز'));
    await settle(tester);
    expect(find.text('لا توجد مقاطع ريلز بعد'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  group('Root', () {
    Future<void> root(WidgetTester tester, {int size = 10}) {
      final account = home.AccountRepo();

      return show(
        tester,
        Root(
          postsRepo: Feeds(),
          homeAccountRepo: account,
          followRepo: home.PeopleRepo(account),
          reelsRepo: repo,
          createReel: (_) async => ReelDraft(
            path: '/nowhere/reel.mp4',
            filename: 'reel.mp4',
            contentType: 'video/mp4',
            size: size,
          ),
        ),
      );
    }

    Future<void> plus(WidgetTester tester) async {
      await tester.tapAt(
        tester.getRect(find.byType(BottomNavigationBar)).center,
      );
      await settle(tester);
    }

    testWidgets('the Reels tab replaces Explore and keeps the bar', (
      tester,
    ) async {
      repo.pages[null] = [reel(1), reel(2), reel(3)];
      await root(tester);
      expect(platform.videos, isEmpty, reason: 'nothing loads before the tab');
      expect(find.text('Explore'), findsNothing);
      await tester.tap(find.text('Reels'));
      await settle(tester);
      expect(platform.playing, contains('/1/'));
      await tester.fling(
        find.byKey(const ValueKey('reel-pages')),
        const Offset(0, -400),
        2000,
      );
      await settle(tester);
      expect(platform.playing, contains('/2/'));
      expect(find.text('Buddies').hitTestable(), findsOneWidget);

      // A second tap returns to the first reel and reloads.
      final reads = repo.feedCursors.length;
      await tester.tap(find.text('Reels').last);
      await settle(tester);
      expect(platform.playing, contains('/1/'));
      expect(repo.feedCursors.length, greaterThan(reads));

      await tester.tap(find.text('Buddies'));
      await settle(tester);
      expect(platform.playing, isNull);
      await close(tester);
    });

    testWidgets('+ offers a post or a reel', (tester) async {
      await root(tester);
      await plus(tester);
      expect(find.byKey(const ValueKey('create-reel')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('create-post')));
      await settle(tester);
      expect(find.byType(CreatePostScreen), findsOneWidget);
      await close(tester);
    });

    testWidgets('a reel whose video is gone can only be discarded', (
      tester,
    ) async {
      repo.mediaAnswers = [MediaStatus.processing];
      await root(tester);
      await plus(tester);
      await tester.tap(find.byKey(const ValueKey('create-reel')));
      await settle(tester);
      expect(
        find.text(
          'The video is no longer on this phone. Create the reel again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsNothing);
      await tester.tap(find.byTooltip('Dismiss'));
      await settle(tester);
      expect(find.text('Discard reel?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await settle(tester);
      expect(find.textContaining('no longer on this phone'), findsNothing);
      await close(tester);
    });

    group('mobile data', () {
      const channel = MethodChannel('travibe/chat_media');
      const mb = 1024 * 1024;
      const question = 'This video is 340 MB. Upload using mobile data?';

      Future<void> post(
        WidgetTester tester, {
        required int size,
        bool mobile = true,
      }) async {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'isMobileData' ? mobile : null,
        );
        const network = EventChannel('travibe/network');
        tester.binding.defaultBinaryMessenger.setMockStreamHandler(
          network,
          MockStreamHandler.inline(
            onListen: (_, events) => events.success(mobile),
          ),
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockStreamHandler(
            network,
            null,
          ),
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          ),
        );
        await root(tester, size: size);
        await plus(tester);
        await tester.tap(find.byKey(const ValueKey('create-reel')));
        await settle(tester);
      }

      // The file does not exist, so the job ends at once; only the choice
      // matters here.
      ReelJobStatus job() => AppCubits.current!.reelUploads.state.jobs.single;
      Future<Object?> saved() async =>
          (await const ReelJobStore().read()).single.draft.wifiOnly;

      testWidgets('over 100 MB: Upload uses it', (tester) async {
        await post(tester, size: 340 * mb);
        expect(find.text(question), findsOneWidget);
        expect(AppCubits.current!.reelUploads.state.jobs, isEmpty);
        await tester.tap(find.text('Upload'));
        await settle(tester);
        expect(job().size, 340 * mb);
        expect(await saved(), isFalse);
        await close(tester);
      });

      testWidgets('over 100 MB: Wait for Wi-Fi holds it', (tester) async {
        await post(tester, size: 340 * mb);
        await tester.tap(find.text('Wait for Wi-Fi'));
        await settle(tester);
        expect(await saved(), isTrue);
        await close(tester);
      });

      testWidgets('100 MB or Wi-Fi: no question', (tester) async {
        await post(tester, size: 100 * mb);
        expect(find.textContaining('Upload using'), findsNothing);
        expect(await saved(), isFalse, reason: 'never pauses');
        await close(tester);
      });

      testWidgets('over 100 MB on Wi-Fi: no question, but it may pause', (
        tester,
      ) async {
        await post(tester, size: 340 * mb, mobile: false);
        expect(find.textContaining('Upload using'), findsNothing);
        expect(await saved(), isTrue);
        await close(tester);
      });

      for (final (locale, message, button) in const [
        (
          Locale('en'),
          'Upload paused: waiting for Wi-Fi',
          'Continue on mobile data',
        ),
        (
          Locale('ar'),
          'توقف الرفع مؤقتًا: في انتظار Wi-Fi',
          'المتابعة ببيانات الهاتف',
        ),
      ]) {
        testWidgets('the paused toast fits a narrow phone ($locale)', (
          tester,
        ) async {
          var continued = 0;
          await show(
            tester,
            Scaffold(
              body: Center(
                child: TravibeToastView(
                  data: TravibeToastData.info(
                    message,
                    actionLabel: button,
                    onAction: () {},
                    actionBelow: true,
                  ),
                  onAction: () => continued++,
                ),
              ),
            ),
            locale: locale,
            size: const Size(320, 640),
          );
          expect(tester.takeException(), isNull);
          final text = tester.renderObject<RenderParagraph>(find.text(message));
          expect(text.didExceedMaxLines, isFalse);
          await tester.tap(find.text(button));
          expect(continued, 1);
          await close(tester);
        });
      }

      test('only a paused upload offers to continue', () {
        TravibeToastData toast({required bool paused}) => reelUploadToast(
          ReelJobStatus(id: 'a', phase: ReelJobPhase.uploading, paused: paused),
          onRetry: () {},
          onContinue: () {},
          onDiscard: () {},
        );
        expect(toast(paused: true).message, 'Upload paused: waiting for Wi-Fi');
        expect(toast(paused: true).actionLabel, 'Continue on mobile data');
        expect(toast(paused: false).actionLabel, isNull);
      });

      testWidgets('the paused reel offers it too', (tester) async {
        final uploads = FixedUploads(repo);
        addTearDown(uploads.close);
        uploads.show(const [
          ReelJobStatus(id: 'c', phase: ReelJobPhase.uploading, paused: true),
        ]);
        await show(
          tester,
          BlocProvider<ReelUploadCubit>.value(
            value: uploads,
            child: myProfile(),
          ),
        );
        await tester.tap(find.text('Reels'));
        await settle(tester);
        final tile = find.byKey(const ValueKey('reel-job-c'));
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await settle(tester);
        expect(find.text('Upload paused: waiting for Wi-Fi'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('reel-continue-mobile')));
        expect(uploads.continued, ['c']);
        await close(tester);
      });

      testWidgets('the Arabic question fits a narrow phone', (tester) async {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async => true,
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          ),
        );
        await show(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => askToWaitForWifi(context, 1024 * mb),
              child: const Text('go'),
            ),
          ),
          locale: const Locale('ar'),
          size: const Size(320, 640),
        );
        await tester.tap(find.text('go'));
        await settle(tester);
        expect(find.textContaining('1024'), findsOneWidget);
        expect(find.text('انتظار Wi-Fi'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await close(tester);
      });
    });

    testWidgets('the tab has a title and sound only; + starts a reel', (
      tester,
    ) async {
      await root(tester);
      await tester.tap(find.text('Reels'));
      await settle(tester);
      expect(find.byType(ReelsScreen), findsOneWidget);
      final bar = find.byType(ReelTopBar);
      expect(
        find.descendant(of: bar, matching: find.text('Reels')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bar, matching: find.byType(ReelGlassButton)),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('reel-mute')), findsOneWidget);
      await plus(tester);
      await tester.tap(find.text('Reel'));
      await settle(tester);
      expect(find.textContaining('no longer on this phone'), findsOneWidget);
      await close(tester);
    });
  });
}
