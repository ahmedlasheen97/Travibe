import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/features/chats/widgets/chat_send_button.dart';
import 'package:travibe/features/chats/widgets/chat_emoji_picker.dart';
import 'package:travibe/features/comments/cubit/comments_cubit.dart';
import 'package:travibe/features/comments/screens/comments_screen.dart';
import 'package:travibe/l10n/app_localizations.dart';

import 'fixtures.dart';

void main() {
  const plugin = MethodChannel('emoji_picker_flutter');
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late MemoryCommentsRepo repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    repo = MemoryCommentsRepo()..items[1] = comment(1);
    messenger.setMockMethodCallHandler(
      plugin,
      (call) async => call.method == 'getSupportedEmojis'
          ? List.filled((call.arguments['source'] as List).length, true)
          : null,
    );
  });
  tearDown(() => messenger.setMockMethodCallHandler(plugin, null));

  final picker = find.byType(ChatEmojiPicker);
  final input = find.byType(TextField);
  EditableTextState field(WidgetTester tester) =>
      tester.state<EditableTextState>(find.byType(EditableText));

  /// The real sheet, or the Post screen's embedded thread.
  Future<void> show(
    WidgetTester tester, {
    bool embedded = false,
    bool disabled = false,
    String locale = 'en',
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
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: embedded
              ? Scaffold(
                  body: BlocProvider(
                    create: (_) =>
                        CommentsCubit(postId: 10, repo: repo)..load(),
                    child: const CommentsThreadView(),
                  ),
                )
              : Scaffold(
                  body: Builder(
                    builder: (context) => IconButton(
                      icon: const Icon(Icons.comment),
                      onPressed: () => CommentsScreen.open(
                        context,
                        postId: 10,
                        repo: repo,
                        commentsDisabled: disabled,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
    if (!embedded) await tester.tap(find.byIcon(Icons.comment));
    await tester.pumpAndSettle();
  }

  for (final embedded in [false, true]) {
    testWidgets(
      '${embedded ? 'Post screen' : 'sheet'}: opens the picker, inserts at the cursor and sends',
      (tester) async {
        await show(tester, embedded: embedded);
        await tester.enterText(input, 'Hello world');
        field(tester).widget.controller.selection =
            const TextSelection.collapsed(offset: 5);
        await tester.tap(find.byTooltip('Show emoji picker'));
        await tester.pumpAndSettle();
        expect(picker, findsOneWidget);
        // The system keyboard stays away while the picker is open.
        expect(
          tester.widget<TextField>(input).keyboardType,
          TextInputType.none,
        );
        await tester.tap(find.text('😀').first);
        await tester.pump();
        await tester.tap(find.text('😀').first);
        await tester.pump();
        expect(field(tester).widget.controller.text, 'Hello😀😀 world');
        expect(picker, findsOneWidget);
        await tester.tap(find.byTooltip('Send'));
        await tester.pumpAndSettle();
        expect(repo.items.values.last.content, 'Hello😀😀 world');
        expect(picker, findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('an emoji alone can be sent; the button and the field bring the '
      'keyboard back', (tester) async {
    await show(tester);
    bool canSend() =>
        tester.widget<ChatSendButton>(find.byType(ChatSendButton)).onPressed !=
        null;
    expect(canSend(), isFalse);
    await tester.tap(find.byTooltip('Show emoji picker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('😀').first);
    await tester.pump();
    expect(canSend(), isTrue);

    await tester.tap(find.byTooltip('Show keyboard'));
    await tester.pumpAndSettle();
    expect(picker, findsNothing);
    expect(field(tester).widget.focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.byTooltip('Show emoji picker'));
    await tester.pumpAndSettle();
    await tester.tap(input);
    await tester.pumpAndSettle();
    expect(picker, findsNothing);
    expect(field(tester).widget.controller.text, '😀');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the picker waits for the keyboard to close', (tester) async {
    await show(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show emoji picker'));
    await tester.pump();
    expect(picker, findsNothing);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(picker, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('replying brings the keyboard back', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Show emoji picker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    expect(picker, findsNothing);
    expect(find.byTooltip('Show emoji picker'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no emoji button when comments are off', (tester) async {
    await show(tester, disabled: true);
    expect(find.byTooltip('Show emoji picker'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Arabic: the button is on the right and inserts', (tester) async {
    await show(tester, locale: 'ar');
    final button = find.byTooltip('إظهار الرموز التعبيرية');
    expect(
      tester.getCenter(button).dx,
      greaterThan(tester.getCenter(input).dx),
    );
    await tester.enterText(input, 'أهلًا');
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('😀').first);
    await tester.pump();
    expect(field(tester).widget.controller.text, 'أهلًا😀');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('fits a small phone', (tester) async {
    await show(tester, size: const Size(320, 568));
    await tester.tap(find.byTooltip('Show emoji picker'));
    await tester.pumpAndSettle();
    expect(picker, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
