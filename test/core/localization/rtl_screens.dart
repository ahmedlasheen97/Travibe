import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/features/auth/screens/login_screen.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/buddies/screens/buddies_screen.dart';
import 'package:travibe/features/calls/cubit/call_cubit.dart';
import 'package:travibe/features/calls/screens/call_screen.dart';
import 'package:travibe/features/chats/data/chat_models.dart';
import 'package:travibe/features/chats/screens/chats_screen.dart';
import 'package:travibe/features/chats/screens/conversation_screen.dart';
import 'package:travibe/features/comments/cubit/comments_cubit.dart';
import 'package:travibe/features/comments/screens/comments_screen.dart';
import 'package:travibe/features/create_post/screens/create_post_screen.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/screens/home_screen.dart';
import 'package:travibe/features/notifications/screens/notifications_screen.dart';
import 'package:travibe/features/onboarding/screens/onboarding_screen.dart';
import 'package:travibe/features/profile/screens/profile_screen.dart';
import 'package:travibe/features/profile/screens/settings_screen.dart';
import 'package:travibe/features/search/screens/search_screen.dart';
import 'package:travibe/features/stories/screens/story_viewer_screen.dart';
import 'package:travibe/l10n/app_localizations.dart';
import 'package:travibe/l10n/l10n.dart';
import 'package:travibe/root.dart';

import '../../features/buddies/buddies_fixtures.dart';
import '../../features/calls/call_fakes.dart';
import '../../features/chats/chat_fakes.dart';
import '../../features/comments/fixtures.dart' as comments;
import '../../features/create_post/fixtures.dart' as create;
import '../../features/home/home_experience_fixtures.dart' as home;
import '../../features/home/home_responsive_ui_test.dart' as responsive;
import '../../features/notifications/notifications_screen_test.dart'
    show InboxRepo;
import '../../features/onboarding/onboarding_fixtures.dart';
import '../../features/profile/fixtures.dart' as profile;
import '../../features/profile/settings_privacy_test.dart' as settings;
import '../../features/search/search_fixtures.dart';
import '../../features/stories/story_viewer_test.dart' as stories;

class _CallState extends CallCubit {
  _CallState(CallState state)
    : super(
        repo: FakeCallsRepo(),
        ringer: FakeCallRinger(),
        notifications: FakeCallNotifications(),
      ) {
    emit(state);
  }
}

/// The main screens in Arabic at one phone width. `AppSizes` is computed once
/// per test file, so each width has its own file.
void rtlScreenTests(Size size, {bool goldens = false}) {
  final preferences = PreferencesManager();
  late FollowCubit follow;
  late BlockCubit block;

  setUpAll(() async {
    L10n.useWesternDigits();
    for (final (family, prefix) in [
      ('Plus Jakarta Sans', 'PlusJakartaSans'),
      ('Cairo', 'Cairo'),
    ]) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
        loader.addFont(rootBundle.load('assets/fonts/$prefix-$weight.ttf'));
      }
      await loader.load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'selected_language': 'ar',
      'language_chosen': true,
      '_token': 'rtl-session',
    });
    await preferences.init();
    final account = home.AccountRepo();
    follow = FollowCubit(repo: home.PeopleRepo(account));
    block = BlockCubit(follow: follow);
  });
  tearDown(() async {
    await block.close();
    await follow.close();
    await preferences.clear();
  });

  Future<void> show(
    WidgetTester tester,
    Widget screen, {
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    const padding = FakeViewPadding(top: 47, bottom: 34);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (_, _) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: follow),
            BlocProvider.value(value: block),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: darkTheme,
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: screen,
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Right-to-left, nothing overflows, and no English is left. [data] lists
  /// what the fixtures themselves write in English.
  void expectArabic(
    WidgetTester tester,
    Type screen, [
    List<String> data = const [],
  ]) {
    expect(tester.takeException(), isNull);
    expect(
      Directionality.of(tester.element(find.byType(screen).first)),
      TextDirection.rtl,
    );
    final allowed = RegExp(
      ['Travibe', 'Google', 'Apple', 'English', '@\\S+', ...data].join('|'),
    );
    final english = <String>{
      for (final text in tester.widgetList<RichText>(find.byType(RichText)))
        if (text.text.style?.fontFamily != 'MaterialIcons' &&
            RegExp('[A-Za-z]{2,}').hasMatch(
              text.text
                  .toPlainText(includePlaceholders: false)
                  .replaceAll(allowed, ''),
            ))
          text.text.toPlainText(),
    };
    expect(english, isEmpty);
    // Every Arabic text is drawn with Cairo, not the phone's own font.
    final otherFont = <String>{};
    for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
      void visit(InlineSpan span, TextStyle inherited) {
        final style = inherited.merge(span.style);
        if (span is! TextSpan) return;
        if (RegExp('[\u0600-\u06FF]').hasMatch(span.text ?? '') &&
            style.fontFamilyFallback?.contains('Cairo') != true) {
          otherFont.add(span.text!);
        }
        for (final child in span.children ?? const <InlineSpan>[]) {
          visit(child, style);
        }
      }

      visit(text.text, const TextStyle());
    }
    expect(otherFont, isEmpty);
  }

  Future<void> golden(WidgetTester tester, String name) async {
    if (!goldens) return;
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  Future<void> close(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  double x(WidgetTester tester, Finder finder) => tester.getCenter(finder).dx;

  testWidgets('login', (tester) async {
    await show(tester, const LoginScreen());
    expectArabic(tester, LoginScreen);
    // The title starts at the right edge, "Forgot password?" ends at the left.
    expect(
      tester.getRect(find.text('أهلًا،\nمرحبًا بعودتك!')).right,
      greaterThan(size.width - 40),
    );
    expect(tester.getRect(find.text('نسيت كلمة المرور؟')).left, lessThan(40));
    await golden(tester, 'login_ar');
    await close(tester);
  });

  testWidgets('onboarding', (tester) async {
    await show(tester, OnboardingScreen(repo: FakeOnboardingRepo()));
    expectArabic(tester, OnboardingScreen, ['.*server.*', 'Server.*', 'AR']);
    expect(
      x(tester, find.text('تخطي')),
      greaterThan(x(tester, find.text('التالي'))),
    );
    await close(tester);
  });

  testWidgets('home and the bottom navigation', (tester) async {
    final account = home.AccountRepo()..followingCount = 2;
    await show(
      tester,
      Root(
        postsRepo: responsive.ResponsivePosts(),
        homeAccountRepo: account,
        followRepo: home.PeopleRepo(account),
        storiesRepo: responsive.ResponsiveStories(),
      ),
    );
    expectArabic(tester, HomeScreen, [
      'Travel.*',
      'Viewer',
      'A very.*',
      'An actual.*',
    ]);
    // For You is on the right and Search at the end of the row: the left.
    expect(
      x(tester, find.text('لك')),
      greaterThan(x(tester, find.text('المتابَعون'))),
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('home-search'))).left,
      lessThan(40),
    );
    expect(
      x(tester, find.text('الرئيسية')),
      greaterThan(x(tester, find.text('الحساب'))),
    );
    // "You" is the first story, on the right.
    expect(
      x(tester, find.byKey(const ValueKey('story-ring-you'))),
      greaterThan(size.width / 2),
    );
    await golden(tester, 'home_ar');
    await close(tester);
  });

  testWidgets('comments', (tester) async {
    final repo = comments.MemoryCommentsRepo();
    repo.items[1] = comments.comment(1, replies: 5);
    repo.items[2] = comments.comment(2);
    final cubit = CommentsCubit(postId: 10, repo: repo);
    addTearDown(cubit.close);
    await cubit.load();
    await show(
      tester,
      BlocProvider.value(
        value: cubit,
        child: const Scaffold(body: CommentsScreen()),
      ),
    );
    expectArabic(tester, CommentsScreen, ['Sara', 'Hello']);
    expect(find.text('رد'), findsNWidgets(2));
    // Emoji on the right of the text, Send on the left, inside one field.
    await tester.enterText(find.byType(TextField), 'أهلًا');
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byType(TextField));
    expect(
      tester.getRect(find.byKey(const ValueKey('comment-send'))).right,
      lessThanOrEqualTo(field.left),
    );
    expect(
      tester.getRect(find.byTooltip('إظهار الرموز التعبيرية')).left,
      greaterThanOrEqualTo(field.right),
    );
    await close(tester);
  });

  testWidgets('create post', (tester) async {
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => CreatePostScreen.open(
              context,
              repo: create.MemoryCreatePostRepo(),
              picker: create.FakePostImagePicker(),
            ),
            child: const Icon(Icons.add),
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expectArabic(tester, CreatePostScreen, ['Sara']);
    // Publish is at the end of the top bar: the left.
    expect(
      x(tester, find.byKey(const ValueKey('post-submit'))),
      lessThan(size.width / 2),
    );
    await close(tester);
  });

  testWidgets('buddies', (tester) async {
    await show(
      tester,
      const BuddiesLandingView(
        sharedInterestTravelers: sampleSharedInterestTravelers,
      ),
    );
    expectArabic(tester, BuddiesLandingView, [
      'Hazem Ali',
      'Nora Ahmed',
      'Camping',
      'Road Trips',
      'Hiking',
      'Food',
    ]);
    await close(tester);
  });

  testWidgets('search', (tester) async {
    await show(tester, SearchScreen(repo: SearchFixture()));
    expectArabic(tester, SearchScreen, ['Traveller']);
    await close(tester);
  });

  testWidgets('profile', (tester) async {
    await show(
      tester,
      ProfileScreen(
        profileRepo: profile.MemoryProfileRepo(),
        postsRepo: profile.EmptyProfilePostsRepo(),
      ),
    );
    expectArabic(tester, ProfileScreen, [
      'Mona Hassan',
      'Exploring Egypt',
      'mona',
    ]);
    expect(
      x(tester, find.text('منشورات')),
      greaterThan(x(tester, find.text('متابعون'))),
    );
    await golden(tester, 'profile_ar');
    await tester.tap(find.text('حول'));
    await tester.pumpAndSettle();
    expectArabic(tester, ProfileScreen, [
      'Mona Hassan',
      'Exploring Egypt',
      'mona',
      'Egyptian',
      'Photography',
      'Solo travel',
    ]);
    await close(tester);
  });

  testWidgets('settings', (tester) async {
    final user = settings.settingsCubit(settings.SettingsApi());
    addTearDown(user.close);
    await show(tester, SettingsScreen(currentUser: user));
    expectArabic(tester, SettingsScreen, [r'\S+@\S+']);
    // Back is on the right and its row values are on the left.
    expect(
      x(tester, find.byType(BackButtonWidget)),
      greaterThan(size.width / 2),
    );
    await golden(tester, 'settings_ar');
    await tester.scrollUntilVisible(find.text('اللغة'), 160);
    expect(find.text('العربية'), findsOneWidget);
    expect(
      x(tester, find.text('اللغة')),
      greaterThan(x(tester, find.text('العربية'))),
    );
    await tester.scrollUntilVisible(find.text('سياسة الخصوصية'), 160);
    await tester.pumpAndSettle();
    expectArabic(tester, SettingsScreen, [r'\S+@\S+']);
    await close(tester);
  });

  testWidgets('notifications', (tester) async {
    Map<String, dynamic> notice(String id, String type) => {
      'id': id,
      'type': type,
      'read_at': null,
      'created_at': DateTime.now()
          .subtract(const Duration(minutes: 20))
          .toIso8601String(),
      'actor': {'id': 8, 'name': 'Sara', 'username': 'sara'},
      'data': <String, dynamic>{},
    };
    await show(
      tester,
      NotificationsScreen(
        repo: InboxRepo()
          ..items = [
            notice('n1', 'post_liked'),
            notice('n2', 'user_followed'),
            notice('n3', 'story_reshared'),
          ],
      ),
    );
    expectArabic(tester, NotificationsScreen, ['Sara']);
    expect(
      find.textContaining('أعجب بمنشورك', findRichText: true),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('chats', (tester) async {
    await show(
      tester,
      ChatsScreen(
        repository: FakeChatRepository()
          ..items = [
            for (var i = 0; i < 4; i++)
              ChatConversation(
                id: '${i + 1}',
                participant: ChatParticipant(id: '${i + 2}', name: 'أحمد $i'),
                preview: 'أهلًا، متى الرحلة؟',
                unread: i == 0 ? 2 : 0,
                lastMessageAt: DateTime.now().subtract(
                  Duration(minutes: 24 + i * 50),
                ),
              ),
          ],
      ),
    );
    expectArabic(tester, ChatsScreen);
    expect(find.text('24 د'), findsOneWidget);
    await golden(tester, 'chats_ar');
    await close(tester);
  });

  testWidgets('conversation', (tester) async {
    final at = DateTime.now();
    final repo = FakeChatRepository()
      ..messageItems = [
        ChatMessage(
          id: '1',
          senderId: '2',
          kind: ChatMessageKind.text,
          text: 'أهلًا',
          createdAt: at,
        ),
        ChatMessage(
          id: '2',
          senderId: 'self',
          kind: ChatMessageKind.text,
          text: 'مرحبًا',
          createdAt: at,
        ),
      ];
    await show(
      tester,
      ConversationScreen(
        repository: repo,
        conversation: conversation,
        currentUserId: 'self',
      ),
    );
    expectArabic(tester, ConversationScreen, [conversation.participant.name]);
    // The same sides as in English: mine on the right.
    expect(
      tester.getRect(find.text('مرحبًا')).right,
      greaterThan(size.width - 40),
    );
    expect(tester.getRect(find.text('أهلًا')).left, lessThan(40));
    expect(find.text('اليوم'), findsOneWidget);
    await close(tester);
  });

  testWidgets('call', (tester) async {
    for (final phase in [CallPhase.outgoing, CallPhase.incoming]) {
      final cubit = _CallState(
        CallLive(
          peer: sara,
          conversationId: '42',
          phase: phase,
          outgoing: phase == CallPhase.outgoing,
          since: DateTime(2026, 1, 1, 16, 1),
          callId: callId,
          muted: false,
          reconnecting: false,
        ),
      );
      addTearDown(cubit.close);
      await show(
        tester,
        BlocProvider<CallCubit>.value(
          value: cubit,
          child: CallScreen(onAccept: () {}),
        ),
        settle: false,
      );
      expectArabic(tester, CallScreen, [sara.name]);
      await close(tester);
    }
  });

  testWidgets('story viewer: tap left is next, tap right is back', (
    tester,
  ) async {
    final repo = stories.ViewerRepo();
    await show(
      tester,
      StoryViewerScreen(
        groups: [
          stories.viewerGroup(7, [1, 2]),
        ],
        initialAuthorId: 7,
        repo: repo,
        imageProvider: (_) => MemoryImage(create.pngBytes),
      ),
      settle: false,
    );
    expectArabic(tester, StoryViewerScreen, ['Traveler 7']);
    // The first story's progress bar is on the right.
    expect(
      x(tester, find.byKey(const ValueKey('story-progress-0'))),
      greaterThan(x(tester, find.byKey(const ValueKey('story-progress-1')))),
    );
    final taps = tester.getRect(
      find.byKey(const ValueKey('story-viewer-taps')),
    );
    await tester.tapAt(Offset(taps.left + 20, taps.center.dy));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(repo.calls.last, 2);
    await tester.tapAt(Offset(taps.right - 20, taps.center.dy));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(repo.calls.last, 1);
    await close(tester);
  });
}
