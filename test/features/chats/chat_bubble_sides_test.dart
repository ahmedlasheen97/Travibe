import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/features/chats/data/chat_models.dart';
import 'package:travibe/features/chats/widgets/chat_widgets.dart';
import 'package:travibe/l10n/app_localizations.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    Locale locale,
    List<(ChatMessage, bool)> messages,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: ListView(
              children: [
                for (final (message, outgoing) in messages)
                  ChatMessageBubble(message: message, outgoing: outgoing),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  ChatMessage message(String id, String text, {ChatLastMessage? replyTo}) =>
      ChatMessage(
        id: id,
        senderId: '7',
        kind: ChatMessageKind.text,
        text: text,
        editedAt: DateTime(2026),
        replyTo: replyTo,
      );

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('mine right, theirs left, text in its own direction '
        '(${locale.languageCode})', (tester) async {
      await show(tester, locale, [
        (message('1', 'Hi'), true),
        (message('2', 'أهلًا'), true),
        (message('3', 'Yes'), false),
        (message('4', 'نعم'), false),
      ]);
      for (final (text, outgoing, direction) in [
        ('Hi', true, TextDirection.ltr),
        ('أهلًا', true, TextDirection.rtl),
        ('Yes', false, TextDirection.ltr),
        ('نعم', false, TextDirection.rtl),
      ]) {
        final rect = tester.getRect(find.text(text));
        if (outgoing) {
          expect(rect.right, 390 - 14, reason: text);
        } else {
          expect(rect.left, 14, reason: text);
        }
        expect(tester.widget<Text>(find.text(text)).textDirection, direction);
      }
      // The line under a bubble is on the bubble's side.
      expect(
        tester.getRect(find.byKey(const ValueKey('chat-edited-1'))).right,
        390,
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('chat-edited-3'))).left,
        0,
      );
      // The square corner points to the sender's side.
      Radius topRight(String text) {
        final box = tester.widget<Container>(
          find
              .ancestor(of: find.text(text), matching: find.byType(Container))
              .first,
        );
        final border = (box.decoration! as BoxDecoration).borderRadius!;
        return border.resolve(TextDirection.rtl).topRight;
      }

      expect(topRight('Hi'), Radius.zero);
      expect(topRight('Yes'), isNot(Radius.zero));
    });

    testWidgets('a short answer sits on its own language\'s side under a '
        'longer quote (${locale.languageCode})', (tester) async {
      final reply = ChatLastMessage.fromJson({
        'id': 9,
        'sender_id': 8,
        'type': 'text',
        'body': 'A much longer message that is being answered',
      });
      await show(tester, locale, [
        (message('1', 'Ok', replyTo: reply), false),
        (message('2', 'نعم', replyTo: reply), false),
      ]);
      for (final (id, text) in [('1', 'Ok'), ('2', 'نعم')]) {
        final quote = tester.getRect(
          find.byKey(ValueKey('chat-reply-quote-$id')),
        );
        final rect = tester.getRect(find.text(text));
        if (text == 'Ok') {
          expect(rect.left, quote.left);
        } else {
          expect(rect.right, quote.right);
        }
      }
    });
  }
}
