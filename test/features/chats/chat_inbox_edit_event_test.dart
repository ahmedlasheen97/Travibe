import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/features/chats/data/chat_broadcast_event.dart';
import 'package:travibe/features/chats/data/chat_models.dart';
import 'package:travibe/features/chats/data/chat_reverb_service.dart';
import 'package:travibe/features/chats/screens/chats_screen.dart';
import 'package:travibe/features/chats/widgets/chat_reverb_host.dart';

import 'conversation_fixtures.dart';
import 'message_requests_test.dart'
    show RequestsRepo, RequestsReverb, requestApp;

ChatConversation thread(int id, String name, String body, {int unread = 2}) {
  final json = conversationJson();
  return ChatConversation.fromJson({
    ...json,
    'id': id,
    'unread_count': unread,
    'other_user': {...json['other_user'] as Map, 'id': id, 'name': name},
    'last_message': {
      ...json['last_message'] as Map,
      'id': id * 10,
      'conversation_id': id,
      'sender_id': id,
      'type': 'text',
      'body': body,
    },
  });
}

class InboxRepo extends RequestsRepo {
  List<ChatConversation> inbox = [
    thread(1, 'Maya', 'First text'),
    thread(2, 'Omar', 'Second text'),
  ];
  int pageReads = 0;
  Completer<void>? gate;

  @override
  Future<ChatPage<ChatConversation>> conversations({
    String? continuation,
    bool requests = false,
  }) async {
    if (requests) return ChatPage(const [], total: 0);
    pageReads++;
    final page = ChatPage(inbox, total: inbox.length);
    await gate?.future;
    return page;
  }
}

void main() {
  final preferences = PreferencesManager();
  late InboxRepo repo;
  late RequestsReverb reverb;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await preferences.init();
    await preferences.saveToken('inbox-edit');
    repo = InboxRepo();
    reverb = RequestsReverb();
  });

  void edited(int conversation, String body, {int? message}) =>
      reverb.hints.add(
        ChatReverbSignal(
          'conversation.updated',
          preferences.sessionRevision,
          ChatConversationUpdated(
            '$conversation',
            ChatLastMessage.fromJson({
              'id': message ?? conversation * 10,
              'conversation_id': conversation,
              'sender_id': conversation,
              'type': 'text',
              'body': body,
              'edited_at': '2026-11-07T10:05:00Z',
            }),
          ),
        ),
      );

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      requestApp(
        ChatReverbScope(
          service: reverb,
          child: ChatsScreen(repository: repo),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    reverb.dispose();
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('the preview changes live; unread, order and requests do not', (
    tester,
  ) async {
    await show(tester);
    final reads = repo.pageReads;
    expect(find.text('2'), findsNWidgets(2));
    edited(2, 'Second, edited');
    await tester.pumpAndSettle();
    expect(find.text('Second, edited'), findsOneWidget);
    expect(find.text('Second text'), findsNothing);
    expect(find.text('2'), findsNWidgets(2));
    expect(top(tester, 'Maya'), lessThan(top(tester, 'Omar')));
    expect(repo.pageReads, reads);
    await close(tester);
  });

  testWidgets('another message or an unknown conversation is ignored', (
    tester,
  ) async {
    await show(tester);
    final reads = repo.pageReads;
    edited(2, 'Older, edited', message: 19);
    edited(9, 'Stranger, edited');
    await tester.pumpAndSettle();
    expect(find.text('Second text'), findsOneWidget);
    expect(find.textContaining('edited'), findsNothing);
    expect(repo.pageReads, reads);
    await close(tester);
  });

  testWidgets('a page requested before the edit cannot bring the old text '
      'back', (tester) async {
    await show(tester);
    final reads = repo.pageReads;
    final gate = repo.gate = Completer<void>();
    reverb.hints.add(
      ChatReverbSignal('reconcile', preferences.sessionRevision),
    );
    await tester.pump();
    expect(repo.pageReads, reads + 1);
    edited(2, 'Second, edited');
    await tester.pump();
    repo.inbox = [
      thread(1, 'Maya', 'First text'),
      thread(2, 'Omar', 'Second, edited'),
    ];
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Second, edited'), findsOneWidget);
    expect(find.text('Second text'), findsNothing);
    expect(
      repo.pageReads,
      reads + 2,
      reason: 'read once more after the stale one',
    );
    await close(tester);
  });
}
