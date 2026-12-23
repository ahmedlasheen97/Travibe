import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/features/chats/cubit/chat_cubit.dart';
import 'package:travibe/features/chats/data/chat_broadcast_event.dart';
import 'package:travibe/features/chats/data/chat_drafts.dart';
import 'package:travibe/features/chats/data/chat_hidden_messages.dart';
import 'package:travibe/features/chats/data/chat_message_reports.dart';
import 'package:travibe/features/chats/data/chat_models.dart';
import 'package:travibe/features/chats/data/chat_repository.dart';
import 'package:travibe/features/chats/data/chat_reverb_service.dart';
import 'package:travibe/features/chats/screens/chats_screen.dart';
import 'package:travibe/features/chats/screens/conversation_screen.dart';
import 'package:travibe/features/chats/widgets/chat_reverb_host.dart';
import 'package:travibe/features/chats/widgets/chat_send_button.dart';

import 'chat_message_menu_test.dart'
    show ReportApi, longPress, me, mockPlatform, option;
import 'message_requests_test.dart';

final now = DateTime.utc(2026, 12, 23, 12);

ChatMessage msg(
  String id, {
  String sender = me,
  ChatMessageKind kind = ChatMessageKind.text,
  String text = 'Old text',
  Duration age = const Duration(minutes: 5),
  DateTime? editedAt,
  DateTime? updatedAt,
  ChatLastMessage? replyTo,
}) => ChatMessage(
  id: id,
  senderId: sender,
  conversationId: '42',
  kind: kind,
  text: text,
  createdAt: now.subtract(age),
  updatedAt: updatedAt ?? now.subtract(age),
  editedAt: editedAt,
  replyTo: replyTo,
);

ChatLastMessage quoteOf(String id, String body) => ChatLastMessage.fromJson({
  'id': int.parse(id),
  'sender_id': int.parse(me),
  'type': 'text',
  'body': body,
  'is_deleted': false,
});

class EditRepo extends RequestsRepo implements ChatEditRepository {
  EditRepo([List<ChatMessage>? items]) {
    isAccepted = true;
    messageItems = items ?? [msg('201')];
  }
  final edits = <(String, String)>[];
  Completer<void>? gate;
  Object? editFailure;
  String inboxPreview = 'Old text';

  @override
  Future<ChatMessage> editMessage(String messageId, String text) async {
    edits.add((messageId, text));
    final gate = this.gate;
    if (gate != null) await gate.future;
    if (editFailure != null) throw editFailure!;
    final edited = messageItems
        .firstWhere((m) => m.id == messageId)
        .copyWith(text: text, editedAt: now);
    messageItems = [
      for (final m in messageItems) m.id == messageId ? edited : m,
    ];
    return edited;
  }

  @override
  Future<ChatPage<ChatConversation>> conversations({
    String? continuation,
    bool requests = false,
  }) async => requests
      ? ChatPage(const [], total: 0)
      : ChatPage([
          ChatConversation(
            id: '42',
            participant: accepted.participant,
            isAccepted: true,
            isBlocked: false,
            canSend: true,
            preview: inboxPreview,
          ),
        ], total: 1);
}

void main() {
  final preferences = PreferencesManager();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await preferences.init();
    await preferences.saveToken('edit-fixture');
  });
  tearDown(() async => preferences.clear());

  group('cubit', () {
    late EditRepo repo;
    late ChatComposerCubit cubit;
    late List<ChatMessage> confirmed;
    setUp(() {
      repo = EditRepo();
      confirmed = [];
      cubit = ChatComposerCubit(
        repository: repo,
        conversation: accepted,
        onSent: (_) {},
        onEdited: confirmed.add,
        editRepository: repo,
      );
    });
    tearDown(() => cubit.close());

    test(
      'shows the new text at once, then hands over the server copy',
      () async {
        repo.gate = Completer();
        cubit.startEdit(msg('201'));
        expect(cubit.state.draft, 'Old text');
        cubit.edit('New text');
        final saving = cubit.saveEdit();
        expect(cubit.state.editing, isNull);
        expect(cubit.state.draft, isEmpty);
        final shown = cubit.state.withEdit(msg('201'));
        expect(shown.text, 'New text');
        expect(shown.editedAt, isNotNull);
        repo.gate!.complete();
        expect(await saving, isNull);
        expect(repo.edits, [('201', 'New text')]);
        expect(confirmed.single.text, 'New text');
        expect(cubit.state.pendingEdits, isEmpty);
      },
    );

    test('a failure rolls back and returns the message', () async {
      repo.editFailure = ApiError(message: 'Too late', statusCode: 403);
      cubit.startEdit(msg('201'));
      cubit.edit('New text');
      expect(await cubit.saveEdit(), 'Too late');
      expect(cubit.state.withEdit(msg('201')).text, 'Old text');
      expect(cubit.state.withEdit(msg('201')).editedAt, isNull);
      expect(confirmed, isEmpty);
    });

    test('empty text is refused and keeps editing', () async {
      cubit.startEdit(msg('201'));
      cubit.edit('   ');
      expect(await cubit.saveEdit(), isNull);
      expect(cubit.state.editing?.id, '201');
      expect(repo.edits, isEmpty);
    });

    test('unchanged text sends nothing and ends the edit', () async {
      cubit.startEdit(msg('201'));
      cubit.edit('Old text ');
      expect(await cubit.saveEdit(), isNull);
      expect(cubit.state.editing, isNull);
      expect(cubit.state.pendingEdits, isEmpty);
      expect(repo.edits, isEmpty);
    });

    test('draft and reply survive an edit; its text is never a draft', () {
      cubit.edit('Half-written');
      cubit.setReply(msg('199', sender: '7'));
      cubit.startEdit(msg('201'));
      cubit.edit('Edit in progress');
      expect(ChatDrafts.instance.read('42'), 'Half-written');
      cubit.cancelEdit();
      expect(cubit.state.draft, 'Half-written');
      expect(cubit.state.replyTo?.id, '199');
    });

    test('an older failing edit does not drop a newer one', () async {
      repo.gate = Completer();
      repo.editFailure = ApiError(message: 'Offline');
      cubit.startEdit(msg('201'));
      cubit.edit('First');
      final first = cubit.saveEdit();
      cubit.startEdit(cubit.state.withEdit(msg('201')));
      cubit.edit('Second');
      final second = cubit.saveEdit();
      repo.gate!.complete();
      expect(await first, 'Offline');
      expect(cubit.state.withEdit(msg('201')).text, 'Second');
      repo.editFailure = null;
      expect(await second, isNull);
      expect(confirmed.single.text, 'Second');
    });

    test('a session change clears the edit and drops its result', () async {
      repo.gate = Completer();
      cubit.startEdit(msg('201'));
      cubit.edit('New text');
      final saving = cubit.saveEdit();
      await Future<void>.delayed(Duration.zero);
      cubit.startEdit(msg('201'));
      await preferences.saveToken('another-account');
      expect(cubit.state.editing, isNull);
      expect(cubit.state.pendingEdits, isEmpty);
      repo.gate!.complete();
      expect(await saving, isNull);
      expect(confirmed, isEmpty);
    });
  });

  group('reconcile', () {
    test('a stale snapshot with the same updated_at keeps the edit', () {
      final edited = msg('201', text: 'New', updatedAt: now, editedAt: now);
      final stale = msg('201', updatedAt: now);
      expect(reconcileChatMessage(edited, stale).text, 'New');
      expect(reconcileChatMessage(stale, edited).text, 'New');
    });

    test('read ticks keep edited_at', () {
      final read = ChatMessagesRead('42', '7', '201', now);
      final item = read.apply([
        msg('201', editedAt: now),
      ], currentUserId: me).single;
      expect(item.delivery, ChatDelivery.seen);
      expect(item.editedAt, now);
    });
  });

  Future<void> open(
    WidgetTester tester,
    ChatRepository repo, {
    RequestsReverb? reverb,
  }) async {
    mockPlatform();
    Widget screen = ConversationScreen(
      conversation: accepted,
      repository: repo,
      currentUserId: me,
      now: () => now,
      hiddenMessages: ChatHiddenMessages(),
      messageReports: ChatMessageReports(apiService: ReportApi()),
    );
    if (reverb != null) {
      screen = ChatReverbScope(service: reverb, child: screen);
    }
    await tester.pumpWidget(requestApp(screen));
    await tester.pumpAndSettle();
  }

  final bar = find.byKey(const ValueKey('chat-edit-bar'));
  final input = find.byType(TextField);
  String typed(WidgetTester tester) =>
      tester.widget<TextField>(input).controller!.text;

  Future<void> startEdit(WidgetTester tester, String text) async {
    await longPress(tester, find.text(text));
    await tester.tap(option('edit'));
    await tester.pumpAndSettle();
  }

  group('menu', () {
    final cases = <String, (ChatMessage, bool)>{
      'my text': (msg('201'), true),
      'my text just under 2 hours': (
        msg('201', age: const Duration(hours: 1, minutes: 59)),
        true,
      ),
      'my text at 2 hours': (msg('201', age: chatEditWindow), false),
      'their text': (msg('201', sender: '7'), false),
      'my voice': (msg('201', kind: ChatMessageKind.audio), false),
      'my video': (msg('201', kind: ChatMessageKind.video), false),
      'my image': (msg('201', kind: ChatMessageKind.image), false),
      'my shared post': (msg('201', kind: ChatMessageKind.post), false),
      'a call': (msg('201', kind: ChatMessageKind.unsupported), false),
    };
    for (final MapEntry(key: name, value: (message, editable))
        in cases.entries) {
      testWidgets('$name: ${editable ? 'Edit' : 'no Edit'}', (tester) async {
        await open(tester, EditRepo([message]));
        // Invoke the bubble's own long-press: media bubbles have other targets.
        final detector = tester
            .widgetList<GestureDetector>(find.byType(GestureDetector))
            .firstWhere((g) => g.onLongPress != null);
        detector.onLongPress!();
        await tester.pumpAndSettle();
        expect(option('deleteForMe'), findsOneWidget);
        expect(option('edit'), editable ? findsOneWidget : findsNothing);
      });
    }

    testWidgets('a deleted message opens no menu', (tester) async {
      await open(tester, EditRepo([msg('201').asDeleted()]));
      await longPress(tester, find.text('Message deleted'));
      expect(option('edit'), findsNothing);
    });
  });

  testWidgets('banner shows the original; X restores the draft', (
    tester,
  ) async {
    await open(tester, EditRepo());
    await tester.enterText(input, 'Half-written');
    await startEdit(tester, 'Old text');
    expect(bar, findsOneWidget);
    expect(find.text('Editing message'), findsOneWidget);
    expect(
      find.descendant(of: bar, matching: find.text('Old text')),
      findsOneWidget,
    );
    expect(typed(tester), 'Old text');
    expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
    await tester.tap(find.byKey(const ValueKey('chat-edit-cancel')));
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(typed(tester), 'Half-written');
  });

  testWidgets('empty text disables save and never offers the mic', (
    tester,
  ) async {
    await open(tester, EditRepo());
    await startEdit(tester, 'Old text');
    await tester.enterText(input, '  ');
    await tester.pump();
    final button = tester.widget<ChatSendButton>(find.byType(ChatSendButton));
    expect(button.tooltip, 'Save edit');
    expect(button.onPressed, isNull);
  });

  testWidgets('save updates the bubble, label and quotes before the reply', (
    tester,
  ) async {
    final repo = EditRepo([
      msg('201'),
      msg(
        '202',
        sender: '7',
        text: 'Answer',
        replyTo: quoteOf('201', 'Old text'),
      ),
    ])..gate = Completer();
    await open(tester, repo);
    expect(find.text('Edited'), findsNothing);
    // The bubble comes first; the other match is the quote.
    await longPress(tester, find.text('Old text').first);
    if (option('edit').evaluate().isEmpty) {
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await longPress(tester, find.text('Old text').last);
    }
    await tester.tap(option('edit'));
    await tester.pumpAndSettle();
    await tester.enterText(input, 'New text');
    await tester.pump();
    await tester.tap(find.byTooltip('Save edit'));
    await tester.pump();
    expect(bar, findsNothing);
    expect(typed(tester), isEmpty);
    expect(find.text('Old text'), findsNothing);
    expect(find.text('New text'), findsNWidgets(2));
    expect(find.text('Edited'), findsOneWidget);
    repo.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('New text'), findsNWidgets(2));
    expect(find.text('Edited'), findsOneWidget);
  });

  testWidgets('a failed save restores the text and shows a toast', (
    tester,
  ) async {
    final repo = EditRepo()
      ..editFailure = ApiError(
        message: 'This message can no longer be edited.',
        statusCode: 403,
      );
    await open(tester, repo);
    await startEdit(tester, 'Old text');
    await tester.enterText(input, 'New text');
    await tester.pump();
    await tester.tap(find.byTooltip('Save edit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Old text'), findsOneWidget);
    expect(find.text('New text'), findsNothing);
    expect(find.text('Edited'), findsNothing);
    expect(find.text('This message can no longer be edited.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('tapping an edited bubble joins the label with the time', (
    tester,
  ) async {
    await open(tester, EditRepo([msg('201', editedAt: now)]));
    expect(find.text('Edited'), findsOneWidget);
    await tester.tap(find.text('Old text'));
    await tester.pumpAndSettle();
    expect(find.text('Edited'), findsNothing);
    expect(find.textContaining(' · Edited · Sent'), findsOneWidget);
  });

  group('realtime', () {
    ChatReverbSignal updated(ChatMessage message) => ChatReverbSignal(
      'message.updated',
      preferences.sessionRevision,
      ChatMessageUpdated(message),
    );

    testWidgets('their edit updates the bubble, label and quotes live', (
      tester,
    ) async {
      final reverb = RequestsReverb();
      await open(
        tester,
        EditRepo([
          msg('201', sender: '7'),
          // Its original (150) is not loaded: only the snapshot can change.
          msg('202', text: 'Mine', replyTo: quoteOf('150', 'Far away')),
        ]),
        reverb: reverb,
      );
      final later = now.add(const Duration(seconds: 1));
      reverb.hints
        ..add(
          updated(
            msg(
              '201',
              sender: '7',
              text: 'Theirs, edited',
              updatedAt: later,
              editedAt: later,
            ),
          ),
        )
        ..add(
          updated(
            msg(
              '150',
              sender: '7',
              text: 'Far, edited',
              updatedAt: later,
              editedAt: later,
            ),
          ),
        );
      await tester.pumpAndSettle();
      expect(find.text('Theirs, edited'), findsOneWidget);
      expect(find.text('Old text'), findsNothing);
      expect(find.text('Edited'), findsOneWidget);
      // Unknown message: quoted text changes, no bubble is added.
      expect(find.text('Far, edited'), findsOneWidget);
      expect(find.text('Far away'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      reverb.dispose();
    });

    testWidgets('a deletion while editing closes the banner', (tester) async {
      final repo = EditRepo();
      final reverb = RequestsReverb();
      await open(tester, repo, reverb: reverb);
      await startEdit(tester, 'Old text');
      repo.messageItems = [repo.messageItems.single.asDeleted()];
      reverb.hints.add(
        ChatReverbSignal('reconcile', preferences.sessionRevision),
      );
      await tester.pumpAndSettle();
      expect(bar, findsNothing);
      expect(typed(tester), isEmpty);
      await tester.pumpWidget(const SizedBox());
      reverb.dispose();
    });

    testWidgets('the inbox preview refreshes', (tester) async {
      final repo = EditRepo();
      final reverb = RequestsReverb();
      await tester.pumpWidget(
        requestApp(
          ChatReverbScope(
            service: reverb,
            child: ChatsScreen(repository: repo),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Old text'), findsOneWidget);
      repo.inboxPreview = 'New text';
      reverb.hints.add(updated(msg('201', text: 'New text')));
      await tester.pumpAndSettle();
      expect(find.text('New text'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      reverb.dispose();
    });
  });
}
