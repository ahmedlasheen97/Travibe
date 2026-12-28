import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/widgets/app_refresh_scroll_view.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/glass_surface.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/features/stories/widgets/post_story_sheet.dart';
import 'package:travibe/features/stories/cubit/story_upload_cubit.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/features/shares/data/post_share_actions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/post_card.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:travibe/features/profile/cubit/profile_cubit.dart';
import 'package:travibe/features/profile/data/profile_model.dart';
import 'package:travibe/features/profile/screens/profile_screen.dart';
import 'package:travibe/features/profile/widgets/profile_avatar.dart';
import 'package:travibe/features/profile/widgets/profile_empty_state.dart';
import 'package:travibe/features/profile/widgets/profile_header_info.dart';
import 'package:travibe/features/profile/widgets/profile_shimmer.dart';
import 'package:travibe/features/profile/widgets/profile_stats.dart';
import 'package:travibe/features/profile/widgets/profile_tabs.dart';
import '../saved/fixtures.dart' as saved;
import 'package:travibe/features/home/data/posts_repo.dart';
import 'package:travibe/features/home/data/posts_page_model.dart';
import 'package:travibe/root.dart';
import 'package:travibe/features/follow/screens/follow_users_screen.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import '../home/home_experience_fixtures.dart' as home;
import 'fixtures.dart';
import 'profile_posts_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final fonts = FontLoader('Plus Jakarta Sans')
      ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf'));
    await fonts.load();
  });
  late MemoryProfileRepo profiles;
  late AuthorPostsRepo posts;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('profile-ui-test');
    profiles = MemoryProfileRepo();
    posts = AuthorPostsRepo();
  });
  tearDown(() => PreferencesManager().clear());

  Future<void> show(
    WidgetTester tester, {
    bool settle = true,
    ValueNotifier<int>? signal,
    CurrentUserCubit? currentUser,
    Widget? child,
    Size size = const Size(390, 844),
    double textScale = 1,
    EdgeInsets padding = EdgeInsets.zero,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final content =
        child ??
        ProfileScreen(
          profileRepo: profiles,
          postsRepo: posts,
          refreshSignal: signal,
        );
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          // The shared darkTheme froze its platform when first built; use
          // the test variant's platform so iOS runs get iOS behavior.
          theme: darkTheme.copyWith(platform: defaultTargetPlatform),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              padding: padding,
            ),
            child: child!,
          ),
          home: currentUser == null
              ? content
              : BlocProvider.value(value: currentUser, child: content),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Future<void> startRefresh(WidgetTester tester) async {
    unawaited(
      tester
          .widget<AppRefreshScrollView>(find.byType(AppRefreshScrollView))
          .onRefresh(),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets(
    'initial skeleton has one dark animation, real header and no spinners',
    (tester) async {
      profiles.hold = true;
      await show(tester, settle: false);
      expect(find.byType(ProfileShimmer), findsOneWidget);
      expect(find.byType(Shimmer), findsOneWidget);
      expect(find.text('My Profile'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
      // Settings: setting-2.svg, white 24, in the 44 glass header circle.
      final settings = find.byKey(const ValueKey('profile-settings'));
      expect(tester.getSize(settings), const Size(44, 44));
      expect(
        find.descendant(of: settings, matching: find.byType(GlassSurface)),
        findsOneWidget,
      );
      final gear = tester.widget<SvgPicture>(
        find.descendant(of: settings, matching: find.byType(SvgPicture)),
      );
      expect(
        (gear.bytesLoader as SvgAssetLoader).assetName,
        'assets/images/icons/setting-2.svg',
      );
      expect((gear.width, gear.height), (24.0, 24.0));
      expect(
        gear.colorFilter,
        const ColorFilter.mode(DarkColors.whiteColor, BlendMode.srcIn),
      );
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.widget<Shimmer>(find.byType(Shimmer)).enabled, isTrue);
      profiles.reads.single.result.complete(profile());
      await tester.pumpAndSettle();
      expect(find.byType(ProfileShimmer), findsNothing);
      expect(find.text('Mona Hassan'), findsOneWidget);
    },
  );

  testWidgets(
    'cached resource displays immediately while its background read is pending',
    (tester) async {
      final current = CurrentUserCubit(profileRepo: profiles);
      addTearDown(current.close);
      await current.load();
      profiles.hold = true;
      await show(tester, currentUser: current, settle: false);
      expect(find.text('Mona Hassan'), findsOneWidget);
      expect(find.byType(ProfileShimmer), findsNothing);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      profiles.reads.last.result.complete(profile());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'profile displays without waiting for author posts; posts use skeleton only',
    (tester) async {
      posts.holdAuthors = true;
      await show(tester, settle: false);
      expect(find.text('Mona Hassan'), findsOneWidget);
      expect(find.byType(ProfilePostSkeleton), findsOneWidget);
      expect(find.byType(ProfileShimmer), findsNothing);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      posts.authorReads.single.result.complete(authorPage(7, [101]));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePostSkeleton), findsNothing);
    },
  );

  testWidgets(
    'coordinated refresh has one top spinner and keeps card elements and geometry',
    (tester) async {
      await show(tester, padding: const EdgeInsets.only(top: 32));
      final avatar = tester.getTopLeft(find.byType(ProfileAvatar));
      final stats = tester.getTopLeft(find.byType(ProfileStats));
      final card = tester.element(find.byType(PostCard).first);
      profiles.hold = true;
      posts.holdAuthors = true;
      await startRefresh(tester);
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      final indicator = tester.widget<CupertinoActivityIndicator>(
        find.byType(CupertinoActivityIndicator),
      );
      expect(indicator.radius, 15);
      expect(indicator.color, DarkColors.whiteColor);
      final rect = tester.getRect(find.byType(CupertinoActivityIndicator));
      expect(rect.center.dx, 195);
      expect(rect.top, greaterThanOrEqualTo(32));
      expect(rect.bottom, lessThanOrEqualTo(avatar.dy + 60));
      // Everything slid down together.
      expect(
        tester.getTopLeft(find.byType(ProfileAvatar)),
        avatar.translate(0, 60),
      );
      expect(
        tester.getTopLeft(find.byType(ProfileStats)),
        stats.translate(0, 60),
      );
      expect(tester.element(find.byType(PostCard).first), same(card));
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      expect(find.byType(ProfileShimmer), findsNothing);
      profiles.reads.last.result.complete(profile());
      await tester.pump();
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      posts.authorReads.last.result.complete(authorPage(7, [101]));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(tester.element(find.byType(PostCard).first), same(card));
    },
  );

  testWidgets(
    'pull gesture suppresses native indicator and uses the coordinated overlay',
    (tester) async {
      await show(tester);
      profiles.hold = true;
      posts.holdAuthors = true;
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      profiles.reads.last.result.complete(profile());
      posts.authorReads.last.result.complete(authorPage(7, [101]));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
    },
  );

  ScrollPosition profileScroll(WidgetTester tester) =>
      Scrollable.of(tester.element(find.byType(ProfileHeaderInfo))).position;

  for (final size in const [Size(390, 844), Size(430, 932)]) {
    testWidgets(
      'no posts on $size: empty profile fits and bounces back',
      (tester) async {
        posts.authors[7] = [];
        await show(tester, size: size);
        expect(find.text('No posts yet'), findsOneWidget);
        expect(find.text('Create Post'), findsNothing);
        final position = profileScroll(tester);
        expect(position.physics, isA<BouncingScrollPhysics>());
        expect(position.physics.parent, isA<AlwaysScrollableScrollPhysics>());
        expect(position.maxScrollExtent, 0);
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(CustomScrollView)),
        );
        // Past touch slop first, then drag beyond the end of the content.
        await gesture.moveBy(const Offset(0, -30));
        await tester.pump();
        await gesture.moveBy(const Offset(0, -200));
        await tester.pump(const Duration(milliseconds: 16));
        // Rubber-bands past the content.
        expect(position.pixels, greaterThan(0));
        await gesture.up();
        await tester.pumpAndSettle();
        // It rests at the top: there is nothing to scroll to.
        expect(position.pixels, 0);
        // Centered in the space left below the tabs.
        final top = tester.getBottomLeft(find.byType(ProfileTabs)).dy;
        final bottom = tester.getBottomLeft(find.byType(CustomScrollView)).dy;
        final empty = tester.getRect(find.byType(ProfileEmptyState));
        expect(empty.top, greaterThanOrEqualTo(top));
        expect(empty.bottom, lessThanOrEqualTo(bottom));
        // The header ends 8 below the tabs; centered in what remains.
        expect(empty.center.dy, closeTo((top + AppSizes.h8 + bottom) / 2, 1));
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant.mobile(),
    );

    testWidgets('empty Saved tab on $size fits and does not scroll', (
      tester,
    ) async {
      posts.authors[7] = [];
      posts.stored = [];
      await show(tester, size: size);
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(find.text('No saved items yet'), findsOneWidget);
      expect(profileScroll(tester).maxScrollExtent, 0);
    });
  }

  testWidgets(
    'pull-to-refresh with no posts shows the white overlay and reloads',
    (tester) async {
      posts.authors[7] = [];
      await show(tester);
      final profileReads = profiles.reads.length;
      final postReads = posts.authorReads.length;
      profiles.hold = true;
      posts.holdAuthors = true;
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final overlay = find.byKey(appRefreshSpinnerKey);
      expect(overlay, findsOneWidget);
      expect(
        tester
            .widget<CupertinoActivityIndicator>(
              find.descendant(
                of: overlay,
                matching: find.byType(CupertinoActivityIndicator),
              ),
            )
            .color,
        DarkColors.whiteColor,
      );
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      expect(profiles.reads.length, profileReads + 1);
      expect(posts.authorReads.length, postReads + 1);
      profiles.reads.last.result.complete(profile());
      posts.authorReads.last.result.complete(authorPage(7, []));
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);
      expect(profileScroll(tester).pixels, 0);
    },
    variant: TargetPlatformVariant.mobile(),
  );

  testWidgets(
    'iPhone SE: taller content scrolls as one page and rests at the end',
    (tester) async {
      posts.authors[7] = [];
      await show(tester, size: const Size(320, 568));
      final position = profileScroll(tester);
      expect(position.maxScrollExtent, greaterThan(0));
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
      await tester.pump(const Duration(milliseconds: 16));
      // Overscrolls past the end, then springs back.
      expect(position.pixels, greaterThan(position.maxScrollExtent));
      await tester.pumpAndSettle();
      expect(position.pixels, position.maxScrollExtent);
      expect(find.text('No posts yet'), findsOneWidget);
    },
    variant: TargetPlatformVariant.mobile(),
  );

  testWidgets(
    'refresh failure resets spinner, retains data and remains retryable',
    (tester) async {
      await show(tester);
      profiles.hold = true;
      posts.holdAuthors = true;
      await startRefresh(tester);
      profiles.reads.last.result.completeError(
        ApiError(message: 'Profile offline'),
      );
      posts.authorReads.last.result.completeError(
        ApiError(message: 'Posts offline'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(find.text('Mona Hassan'), findsOneWidget);
      expect(find.byType(PostCard), findsOneWidget);
      expect(find.text('Profile offline'), findsOneWidget);
      await startRefresh(tester);
      profiles.reads.last.result.complete(profile());
      posts.authorReads.last.result.complete(authorPage(7, [101]));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
    },
  );

  testWidgets('repeat pull and re-tap events share one request pair', (
    tester,
  ) async {
    final signal = ValueNotifier(0);
    addTearDown(signal.dispose);
    await show(tester, signal: signal);
    profiles.hold = true;
    posts.holdAuthors = true;
    await startRefresh(tester);
    await startRefresh(tester);
    signal.value++;
    signal.value++;
    await tester.pump();
    expect(profiles.reads, hasLength(2));
    expect(posts.authorReads, hasLength(2));
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    profiles.reads.last.result.complete(profile());
    posts.authorReads.last.result.complete(authorPage(7, [101]));
    await tester.pumpAndSettle();
  });

  testWidgets('About selection and scroll position survive refresh', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    scroll.jumpTo(90);
    await tester.pump();
    profiles.hold = true;
    await startRefresh(tester);
    expect(
      tester.widget<ProfileTabs>(find.byType(ProfileTabs)).selected,
      ProfileTab.about,
    );
    expect(scroll.pixels, 150); // 90 below the gap: nothing moved.
    expect(posts.authorReads, hasLength(1));
    profiles.reads.last.result.complete(profile());
    await tester.pumpAndSettle();
    expect(scroll.pixels, 90);
    expect(
      tester.widget<ProfileTabs>(find.byType(ProfileTabs)).selected,
      ProfileTab.about,
    );
  });

  testWidgets(
    'Saved refresh keeps the selected tab and waits for profile plus saved posts',
    (tester) async {
      final signal = ValueNotifier(0);
      addTearDown(signal.dispose);
      await show(tester, signal: signal);
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      final card = tester.element(find.byType(PostCard).first);
      profiles.hold = true;
      posts.holdReads = true;
      signal.value++;
      signal.value++;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(profiles.reads, hasLength(2));
      expect(posts.reads, hasLength(2));
      expect(posts.authorReads, hasLength(1));
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      expect(
        tester.widget<ProfileTabs>(find.byType(ProfileTabs)).selected,
        ProfileTab.saved,
      );
      expect(tester.element(find.byType(PostCard).first), same(card));
      profiles.reads.last.result.complete(profile());
      await tester.pump();
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      posts.reads.last.result.complete(saved.savedPage([1]));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.element(find.byType(PostCard).first), same(card));
    },
  );

  testWidgets(
    'background profile revalidation never shows the explicit refresh overlay',
    (tester) async {
      await show(tester);
      final cubit = tester
          .element(find.byType(ProfileHeaderInfo))
          .read<ProfileCubit>();
      profiles.hold = true;
      final request = cubit.refresh();
      await tester.pump();
      expect(find.text('Mona Hassan'), findsOneWidget);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(ProfileShimmer), findsNothing);
      profiles.reads.last.result.complete(profile());
      await request;
      await tester.pumpAndSettle();
    },
  );

  testWidgets('pagination retains cursor behavior without a page-top spinner', (
    tester,
  ) async {
    posts.authorLast = 2;
    await show(tester);
    posts.holdAuthors = true;
    await tester.ensureVisible(find.text('Load more'));
    await tester.tap(find.text('Load more'));
    await tester.pump();
    expect(find.byKey(appRefreshSpinnerKey), findsNothing);
    // The small one below the posts.
    expect(tester.widget<AppSpinner>(find.byType(AppSpinner)).large, isFalse);
    expect(posts.authorReads.last.page, 2);
    posts.authorReads.last.result.complete(
      authorPage(7, [101, 102], page: 2, last: 2),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PostCard), findsNWidgets(2));
  });

  testWidgets(
    'statistics share one rounded border and two dividers with orange counts',
    (tester) async {
      await show(tester);
      final scope = find.byType(ProfileStats);
      final containers = tester.widgetList<Container>(
        find.descendant(of: scope, matching: find.byType(Container)),
      );
      final bordered = containers.where(
        (c) =>
            c.decoration is BoxDecoration &&
            (c.decoration! as BoxDecoration).border != null &&
            (c.decoration! as BoxDecoration).borderRadius != null,
      );
      expect(bordered, hasLength(1));
      expect(
        (bordered.single.decoration! as BoxDecoration).borderRadius,
        BorderRadius.circular(20),
      );
      expect(
        find.descendant(of: scope, matching: find.byType(VerticalDivider)),
        findsNWidgets(2),
      );
      for (final label in ['5', '12', '4']) {
        expect(
          tester
              .widget<Text>(
                find.descendant(of: scope, matching: find.text(label)),
              )
              .style!
              .color,
          DarkColors.primaryColor,
        );
      }
      final sections = tester.widgetList<Expanded>(
        find.descendant(of: scope, matching: find.byType(Expanded)),
      );
      expect(sections.map((e) => e.flex), [1, 1, 1]);
    },
  );

  testWidgets(
    'bio wraps naturally into two lines and actions are compact equal grey pills',
    (tester) async {
      final bio =
          'A long bio 🌍\nwith several lines\nand more text that remains stored';
      profiles.result = ProfileModel.fromJson({
        ...profileJson(),
        'bio': bio,
        'url': 'https://example.invalid/u/7',
      });
      await show(tester);
      final text = tester.widget<Text>(find.text(bio));
      expect(text.style!.color, DarkColors.whiteColor);
      expect(text.style!.fontSize, 16);
      expect(text.style!.fontFamily, 'Plus Jakarta Sans');
      expect(text.style!.fontWeight, FontWeight.w400);
      expect(text.maxLines, 2);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.softWrap, isTrue);
      expect(text.textAlign, TextAlign.center);
      expect(profiles.result!.bio, bio);
      final share = find.widgetWithText(FilledButton, 'Share Profile');
      final edit = find.widgetWithText(FilledButton, 'Edit Profile');
      expect(tester.getSize(share), tester.getSize(edit));
      expect(tester.getSize(edit).height, 44);
      expect(tester.getTopLeft(edit).dx - tester.getTopRight(share).dx, 12);
      expect(tester.widget<FilledButton>(share).onPressed, isNotNull);
      expect(tester.widget<FilledButton>(edit).onPressed, isNotNull);
      for (final finder in [share, edit]) {
        expect(
          tester
              .widget<FilledButton>(finder)
              .style!
              .backgroundColor!
              .resolve({}),
          DarkColors.darkgreyColor,
        );
      }
    },
  );

  testWidgets(
    'my header: 128 picture with add-story badge, Figma type and 44 buttons',
    (tester) async {
      await show(tester);
      expect(
        tester.getSize(find.byKey(const ValueKey('profile-avatar'))),
        const Size(128, 128),
      );
      final badge = find.byKey(const ValueKey('profile-add-story'));
      expect(tester.getSize(badge), const Size(32, 32));

      TextStyle style(String key) =>
          tester.widget<Text>(find.byKey(ValueKey(key))).style!;
      expect(style('profile-name').fontSize, AppSizes.sp20);
      expect(style('profile-name').color, DarkColors.whiteColor);
      expect(style('profile-username').fontSize, AppSizes.sp14);
      expect(style('profile-username').color, const Color(0xFFBDBCBB));
      expect(style('profile-bio').fontSize, AppSizes.sp16);
      expect(style('profile-bio').color, DarkColors.whiteColor);

      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.text('Edit Profile'),
                matching: find.byType(FilledButton),
              ),
            )
            .height,
        44,
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('post-author-avatar')).first),
        const Size(40, 40),
      );
    },
  );

  testWidgets('the "+" opens the add-story sheet over my Profile', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.byKey(const ValueKey('profile-add-story')));
    await tester.pumpAndSettle();
    expect(find.byType(PostStorySheet), findsOneWidget);
    await tester.tapAt(const Offset(10, 100));
    await tester.pumpAndSettle();
    expect(find.byType(PostStorySheet), findsNothing);
    expect(find.byKey(const ValueKey('profile-avatar')), findsOneWidget);
  });

  testWidgets('a finished background Story upload refreshes my profile', (
    tester,
  ) async {
    final uploads = StoryUploadCubit();
    addTearDown(uploads.close);
    await show(
      tester,
      child: BlocProvider.value(
        value: uploads,
        child: ProfileScreen(profileRepo: profiles, postsRepo: posts),
      ),
    );
    final before = profiles.reads.length;
    // ignore: invalid_use_of_protected_member
    uploads.emit(const StoryUploading(progress: .5));
    await tester.pumpAndSettle();
    expect(profiles.reads.length, before);
    // ignore: invalid_use_of_protected_member
    uploads.emit(const StoryUploadDone(null));
    await tester.pumpAndSettle();
    expect(profiles.reads.length, before + 1);
  });

  testWidgets('Share Profile shares the backend url via the native sheet', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(PostShareActions.channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(PostShareActions.channel, null),
    );
    profiles.result = ProfileModel.fromJson({
      ...profileJson(),
      'url': 'https://example.invalid/u/7',
    });
    await show(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Share Profile'));
    await tester.pump();
    expect(calls.single.method, 'share');
    final args = calls.single.arguments as Map;
    expect(args['url'], 'https://example.invalid/u/7');
    expect(args.containsKey('text'), isFalse);
    expect(args['width'], greaterThan(0));
  });

  testWidgets('without a backend url Share Profile is hidden', (tester) async {
    for (final url in [
      null,
      '',
      'http://example.invalid/u/7',
      'travibe://users/7',
    ]) {
      profiles.result = ProfileModel.fromJson({...profileJson(), 'url': url});
      await show(tester);
      expect(find.text('Share Profile'), findsNothing, reason: '$url');
      expect(find.widgetWithText(FilledButton, 'Edit Profile'), findsOneWidget);
    }
  });

  for (final width in [390.0, 320.0]) {
    testWidgets('bio width is constrained and centered at $width', (
      tester,
    ) async {
      const longBio =
          'Exploring the world, meeting people and sharing stories. '
          'Enjoying beautiful cities, local culture and new adventures every day. '
          'More memories and many more places still to discover.';
      await show(
        tester,
        size: Size(width, 844),
        child: const Scaffold(
          body: Center(
            child: ProfileHeaderInfo(
              name: 'Mona',
              username: '@mona',
              bio: longBio,
            ),
          ),
        ),
      );
      final rect = tester.getRect(find.text(longBio));
      expect(rect.width, width == 390 ? 290 : 240);
      expect(rect.center.dx, closeTo(width / 2, .01));
      expect(tester.widget<Text>(find.text(longBio)).data, longBio);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(longBio),
      );
      expect(paragraph.didExceedMaxLines, isTrue);
      await show(
        tester,
        size: Size(width, 844),
        child: const Scaffold(
          body: Center(
            child: ProfileHeaderInfo(
              name: 'Mona',
              username: '@mona',
              bio: 'Short bio',
            ),
          ),
        ),
      );
      final shortRect = tester.getRect(find.text('Short bio'));
      expect(shortRect.width, lessThan(240));
      expect(shortRect.center.dx, closeTo(width / 2, .01));
    });
  }

  testWidgets('empty bio reserves no paragraph height', (tester) async {
    Future<double> height(String bio) async {
      await show(
        tester,
        child: Scaffold(
          body: ProfileHeaderInfo(name: 'Mona', username: '@mona', bio: bio),
        ),
      );
      return tester.getSize(find.byType(ProfileHeaderInfo)).height;
    }

    final empty = await height('');
    expect(await height('   '), empty);
    expect(await height('Short bio'), greaterThan(empty));
  });

  testWidgets('disposal and session replacement cannot expose old responses', (
    tester,
  ) async {
    await show(tester);
    profiles.hold = true;
    posts.holdAuthors = true;
    await startRefresh(tester);
    final oldProfile = profiles.reads.last;
    final oldPosts = posts.authorReads.last;
    await PreferencesManager().clearSession();
    await tester.pump();
    oldProfile.result.complete(profile(name: 'Old account'));
    oldPosts.result.complete(authorPage(7, [101]));
    await tester.pump();
    expect(find.text('Old account'), findsNothing);
    expect(find.byType(PostCard), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('small screens and larger text do not overflow', (tester) async {
    posts.authors[7] = [];
    profiles.result = ProfileModel.fromJson({
      ...profileJson(),
      'bio': 'A natural short bio 🌍',
    });
    await show(tester, size: const Size(320, 568), textScale: 1.6);
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.text('A natural short bio 🌍')).maxLines,
      2,
    );
  });

  testWidgets(
    'Root Profile re-tap refreshes once; returning from another tab uses cache',
    (tester) async {
      final feeds = home.EmptyPostsRepo();
      final account = home.AccountRepo();
      await show(
        tester,
        child: Root(
          postsRepo: _RootPosts(posts, feeds),
          profileRepo: profiles,
          homeAccountRepo: account,
          followRepo: home.PeopleRepo(account),
        ),
      );
      BottomNavigationBar nav() =>
          tester.widget<BottomNavigationBar>(find.byType(BottomNavigationBar));
      nav().onTap!(4);
      await tester.pumpAndSettle();
      profiles.hold = true;
      posts.holdAuthors = true;
      nav().onTap!(4);
      nav().onTap!(4);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(profiles.reads, hasLength(2));
      expect(posts.authorReads, hasLength(2));
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      profiles.reads.last.result.complete(profile());
      posts.authorReads.last.result.complete(authorPage(7, [101]));
      await tester.pumpAndSettle();
      final reads = profiles.reads.length;
      nav().onTap!(0);
      await tester.pumpAndSettle();
      nav().onTap!(4);
      await tester.pumpAndSettle();
      expect(profiles.reads.length, reads);
      expect(posts.authorReads, hasLength(2));
      await tester.tap(find.text('Followers'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<FollowUsersScreen>(find.byType(FollowUsersScreen)).type,
        FollowListType.followers,
      );
      expect(
        tester.widget<FollowUsersScreen>(find.byType(FollowUsersScreen)).userId,
        '7',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ProfileStats),
          matching: find.text('Following'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<FollowUsersScreen>(find.byType(FollowUsersScreen)).type,
        FollowListType.following,
      );
      expect(
        tester.widget<FollowUsersScreen>(find.byType(FollowUsersScreen)).userId,
        '7',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
    },
  );
}

class _RootPosts extends PostsRepo {
  _RootPosts(this.authors, this.feeds);
  final AuthorPostsRepo authors;
  final home.EmptyPostsRepo feeds;
  @override
  Future<PostsPageModel> getUserPosts({
    required int userId,
    String? cursor,
    int perPage = 15,
  }) => authors.getUserPosts(userId: userId, cursor: cursor, perPage: perPage);
  @override
  Future<PostsPageModel> getPosts({
    FeedType feed = FeedType.explore,
    String? cursor,
    int perPage = 15,
  }) => feeds.getPosts(feed: feed, cursor: cursor, perPage: perPage);
}
