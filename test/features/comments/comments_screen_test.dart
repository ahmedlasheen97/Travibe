import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/features/comments/widgets/comment_row.dart';
import 'package:travibe/features/comments/cubit/comments_cubit.dart';
import 'package:travibe/features/comments/screens/comments_screen.dart';
import 'package:travibe/features/home/data/report_reason.dart';
import 'fixtures.dart';

void main() {
  late MemoryCommentsRepo repo;
  late CommentsCubit cubit;
  setUp(() {
    repo = MemoryCommentsRepo();
    cubit = CommentsCubit(postId: 10, repo: repo);
  });
  tearDown(() => cubit.close());
  Future<void> show(WidgetTester tester, {bool disabled = false}) async {
    await cubit.load();
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, child) => MaterialApp(
          theme: darkTheme,
          home: BlocProvider.value(
            value: cubit,
            // CommentsScreen.open hosts the sheet in its own Scaffold.
            child: Scaffold(body: CommentsScreen(commentsDisabled: disabled)),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'empty list can submit text and clears the composer only on success',
    (tester) async {
      await show(tester);
      expect(find.text('No comments yet'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'New comment');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(find.text('Comments'), findsOneWidget);
      expect(find.text('1'), findsWidgets);
      expect(find.text('New comment'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    },
  );
  testWidgets('spaces alone cannot be sent, as a comment or as an edit', (
    tester,
  ) async {
    bool enabled() =>
        find.byKey(const ValueKey('comment-send')).evaluate().isNotEmpty;
    repo.items[1] = comment(1);
    await show(tester);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(enabled(), isFalse);
    await tester.enterText(find.byType(TextField), ' Hi ');
    await tester.pump();
    expect(enabled(), isTrue);
    await tester.tap(find.byTooltip('Comment options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Save'), findsOneWidget);
    expect(enabled(), isTrue);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(enabled(), isFalse);
  });
  testWidgets(
    'inline replies share the Cubit and synchronize counts without navigation',
    (tester) async {
      repo.items[1] = comment(1);
      await show(tester);
      await tester.tap(find.text('Reply'));
      await tester.pumpAndSettle();
      expect(find.text('Replying to Sara'), findsOneWidget);
      expect(find.text('No replies yet'), findsOneWidget);
      expect(find.byType(CommentsScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'A reply');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(repo.items[100]!.parentId, 1);
      expect(find.text('A reply'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('comment-count'))).data,
        '2',
      );
      await tester.tap(find.text('Hide replies').first);
      await tester.pumpAndSettle();
      expect(find.text('A reply'), findsNothing);
      await tester.tap(find.text('View 1 reply'));
      await tester.pumpAndSettle();
      expect(find.text('A reply'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'backend failure retains the draft and shows the original message',
    (tester) async {
      await show(tester);
      repo.mutationError = ApiError(
        message: 'Comments disabled',
        statusCode: 422,
      );
      await tester.enterText(find.byType(TextField), 'Draft');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(find.text('Comments disabled'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Draft',
      );
      expect(repo.items, isEmpty);
    },
  );
  testWidgets('disabled creation still permits an authorized text edit', (
    tester,
  ) async {
    repo.items[1] = comment(1);
    await show(tester, disabled: true);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Edited');
    await tester.pump();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Edited'), findsOneWidget);
    expect(repo.writes, ['edit']);
    expect(find.byType(TextField), findsNothing);
  });
  testWidgets(
    'modal matches sheet geometry and keeps composer above keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, child) => MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => CommentsScreen.open(
                    context,
                    postId: 10,
                    repo: repo,
                    initialCount: 1200,
                  ),
                  child: const Text('Open comments'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open comments'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('1.2K'), findsOneWidget);
      final sheet = tester.getRect(find.byType(CommentsScreen));
      expect(sheet.top, 230);
      expect(sheet.height, 614);
      expect(tester.getTopLeft(find.text('Comments')).dx, 20);
      final input = tester.widget<TextField>(find.byType(TextField));
      expect(input.decoration!.filled, isFalse);
      expect(input.style!.color, Colors.white);
      // The send icon takes no space until there is text.
      final send = find.byKey(const ValueKey('comment-send'));
      expect(send, findsNothing);
      final empty = tester.getSize(find.byType(TextField)).width;
      await tester.enterText(find.byType(TextField), 'Hi');
      await tester.pump();
      expect(tester.getSize(send), const Size(44, 44));
      expect(tester.getSize(find.byType(TextField)).width, empty - 36);
      await tester.enterText(find.byType(TextField), ' \n ');
      await tester.pump();
      expect(send, findsNothing);
      expect(tester.getSize(find.byType(TextField)).width, empty);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.byType(TextField)).dy,
        lessThanOrEqualTo(544),
      );
      expect(tester.takeException(), isNull);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 60));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets('explicit row typography and avatar size ignore legacy theme', (
    tester,
  ) async {
    repo.items[1] = comment(1);
    await show(tester);
    final name = tester.widget<Text>(find.text('Sara'));
    expect(name.style!.fontSize, 14);
    expect(name.style!.fontWeight, FontWeight.w600);
    expect(name.style!.color, Colors.white);
    expect(name.style!.decoration, TextDecoration.none);
    final avatar = find.descendant(
      of: find.byType(CommentRow),
      matching: find.byType(ClipOval),
    );
    expect(tester.getSize(avatar), const Size(32, 32));
    expect(tester.takeException(), isNull);
  });

  testWidgets('refresh and count sync stay silent while comments are visible', (
    tester,
  ) async {
    repo.items[1] = comment(1);
    await show(tester);
    await tester.pumpAndSettle();
    repo.holdReads = true;
    repo.holdCounts = true;
    final refresh = cubit.load();
    final sync = cubit.synchronize();
    await tester.pump();
    await tester.pump();
    expect(cubit.state.thread(null).refreshing, isTrue);
    expect(cubit.state.syncing, isTrue);
    expect(find.byType(CommentRow), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    repo.holdReads = false;
    repo.holdCounts = false;
    repo.reads.last.result.complete(page([comment(1)]));
    repo.counts.single.complete(1);
    await Future.wait([refresh, sync]);
    await tester.pumpAndSettle();
  });
  testWidgets('refresh of an empty thread shows one small spinner at the top', (
    tester,
  ) async {
    await show(tester);
    await tester.pumpAndSettle();
    expect(find.text('No comments yet'), findsOneWidget);
    repo.holdReads = true;
    repo.holdCounts = true;
    final refresh = cubit.load();
    final sync = cubit.synchronize();
    await tester.pump();
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    repo.holdReads = false;
    repo.holdCounts = false;
    repo.reads.last.result.complete(page(const []));
    repo.counts.single.complete(0);
    await Future.wait([refresh, sync]);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
  });
  testWidgets('count sync of an empty thread shows one small spinner', (
    tester,
  ) async {
    await show(tester);
    await tester.pumpAndSettle();
    repo.holdCounts = true;
    final sync = cubit.synchronize();
    await tester.pump();
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    repo.holdCounts = false;
    repo.counts.single.complete(0);
    await sync;
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
  });
  testWidgets('loading and failed reads recover through Retry', (tester) async {
    repo.holdReads = true;
    final pending = cubit.load();
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, child) => MaterialApp(
          home: BlocProvider.value(value: cubit, child: const CommentsScreen()),
        ),
      ),
    );
    expect(find.byType(AppSpinner), findsOneWidget);
    repo.holdReads = false;
    repo.reads.single.result.completeError(
      ApiError(message: 'Connection failed'),
    );
    await pending;
    await tester.pumpAndSettle();
    expect(find.text('Connection failed'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No comments yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Report', () {
    Future<void> openMenu(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Comment options'));
      await tester.pumpAndSettle();
    }

    testWidgets('own comments have no Report', (tester) async {
      repo.items[1] = comment(1);
      await show(tester);
      await openMenu(tester);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Report'), findsNothing);
    });

    testWidgets('others\' comments offer Report beside Delete for the post '
        'owner', (tester) async {
      repo.items[1] = comment(1, canEdit: false);
      await show(tester);
      await openMenu(tester);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('Report'), findsOneWidget);
    });

    testWidgets('reports with the shared reason sheet and thanks', (
      tester,
    ) async {
      repo.items[1] = comment(1, canEdit: false, canDelete: false);
      await show(tester);
      await openMenu(tester);
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      expect(find.text('Why are you reporting this?'), findsOneWidget);
      await tester.tap(find.text('Harassment'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Report'));
      await tester.pumpAndSettle();
      expect(repo.reports, [(1, ReportReason.harassment, null)]);
      expect(find.text("Thanks, we'll review this comment"), findsOneWidget);
      // Reporting keeps the comment listed and writes nothing else.
      expect(find.text('Hello'), findsOneWidget);
      expect(repo.writes, isEmpty);
    });

    testWidgets('an already-pending report says so', (tester) async {
      repo
        ..items[1] = comment(1, canEdit: false, canDelete: false)
        ..reportError = ApiError(
          message: 'You have already reported this content.',
          statusCode: 422,
        );
      await show(tester);
      await openMenu(tester);
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spam or scam'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Report'));
      await tester.pumpAndSettle();
      expect(
        find.text("You've already reported this comment. We're reviewing it."),
        findsOneWidget,
      );
    });
  });

  group('Delete', () {
    Future<void> openMenu(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Comment options'));
      await tester.pumpAndSettle();
    }

    Future<void> openConfirm(WidgetTester tester) async {
      await openMenu(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete comment?'), findsOneWidget);
    }

    testWidgets('is hidden when the server does not allow it', (tester) async {
      repo.items[1] = comment(1, canEdit: false, canDelete: false);
      await show(tester);
      await openMenu(tester);
      expect(find.text('Report'), findsOneWidget);
      expect(find.text('Delete'), findsNothing);
    });

    testWidgets('Cancel keeps the comment', (tester) async {
      repo.items[1] = comment(1);
      await show(tester);
      await openConfirm(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      expect(repo.writes, isEmpty);
    });

    testWidgets('disappears at once, and a failure returns it with a toast', (
      tester,
    ) async {
      repo.items[1] = comment(1);
      await show(tester);
      await openConfirm(tester);
      repo.writeGate = Completer<void>();
      await tester.tap(find.text('Delete').last);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(repo.writes, ['delete']);
      expect(find.text('Hello'), findsNothing);
      repo.mutationError = ApiError(message: 'No connection');
      repo.writeGate!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('No connection'), findsOneWidget);
      expect(find.textContaining('Restore'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets("someone else's comment on my post has no Restore", (
      tester,
    ) async {
      repo.items[1] = comment(1, canEdit: false);
      await show(tester);
      await openConfirm(tester);
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(repo.items, isEmpty);
      expect(find.text('Hello'), findsNothing);
      expect(find.textContaining('Restore'), findsNothing);
    });
  });

  testWidgets('delete and restore remain available inside the sheet', (
    tester,
  ) async {
    repo.items[1] = comment(1);
    await show(tester);
    await tester.tap(find.byTooltip('Comment options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(repo.items, isEmpty);
    await tester.tap(find.text('Restore: Hello'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
    expect(repo.writes, ['delete', 'restore']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'reply pagination failure preserves replies and retries the next page',
    (tester) async {
      repo.items[1] = comment(1, content: 'Parent');
      for (var i = 2; i <= 4; i++) {
        repo.items[i] = comment(i, parentId: 1, content: 'Reply $i');
      }
      await show(tester);
      await tester.tap(find.text('View 3 replies'));
      await tester.pumpAndSettle();
      expect(find.text('Reply 4'), findsOneWidget);
      repo.readError = ApiError(message: 'Next page failed');
      await tester.ensureVisible(find.text('Load more replies'));
      await tester.tap(find.text('Load more replies'));
      await tester.pumpAndSettle();
      expect(find.text('Next page failed'), findsOneWidget);
      expect(find.text('Reply 4'), findsOneWidget);
      repo.readError = null;
      await tester.ensureVisible(find.text('Retry'));
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Reply 2'), findsOneWidget);
      expect(repo.reads.last.page, 2);
      expect(repo.reads.last.parentId, 1);
      expect(tester.takeException(), isNull);
    },
  );

  Future<void> pushed(WidgetTester tester) async {
    await cubit.load();
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, child) => MaterialApp(
          theme: darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => BlocProvider.value(
                      value: cubit,
                      child: const CommentsScreen(),
                    ),
                  ),
                ),
                child: const Text('Open comments'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open comments'));
    await tester.pumpAndSettle();
  }

  testWidgets('back with an empty composer closes without asking', (
    tester,
  ) async {
    await pushed(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard comment?'), findsNothing);
    expect(find.byType(CommentsScreen), findsNothing);
  });

  testWidgets('back with a typed comment asks; Cancel keeps the draft', (
    tester,
  ) async {
    await pushed(tester);
    await tester.enterText(find.byType(TextField), 'Half written');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard comment?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(CommentsScreen), findsOneWidget);
    expect(find.text('Half written'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(CommentsScreen), findsNothing);
    expect(repo.items, isEmpty);
  });
}
