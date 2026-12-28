import 'dart:async';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/media/media_upload_service.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/features/chats/data/chat_media_selection.dart';
import 'package:travibe/features/chats/data/chat_models.dart';
import 'package:travibe/features/chats/screens/conversation_screen.dart';
import 'package:travibe/features/chats/widgets/chat_pending_media_bubble.dart';
import 'package:travibe/features/chats/widgets/chat_send_button.dart';
import 'package:travibe/features/chats/widgets/chat_widgets.dart';
import 'chat_badge_images_test.dart' show WaitingImageUpload;
import 'chat_fakes.dart';
import 'chat_interactions_test.dart' show png;
import 'chat_media_queue_send_test.dart' show MediaRepositoryFake;
import 'chat_widgets_test.dart' show harness;

/// Each text send waits on its own completer so tests control the order.
class QueuedSendRepo extends FakeChatRepository {
  QueuedSendRepo() {
    messageItems = [];
  }
  final texts = <String>[];
  final pending = <Completer<ChatMessage>>[];
  @override
  Future<ChatMessage> sendText(String id, String text) {
    sends++;
    texts.add(text);
    final completer = Completer<ChatMessage>();
    pending.add(completer);
    return completer.future;
  }

  void confirm(int index) => pending[index].complete(
    ChatMessage(
      id: '${100 + index}',
      senderId: 'self',
      conversationId: conversation.id,
      kind: ChatMessageKind.text,
      text: texts[index],
    ),
  );
}

/// Upload that stays at 50% until completed, and aborts when cancelled.
class CancellableUpload extends WaitingImageUpload {
  @override
  Future<int> upload({
    required String filename,
    required String contentType,
    required Uint8List bytes,
    required bool Function() isActive,
    required CancelToken cancelToken,
    required void Function(MediaUploadStage) onStage,
    void Function(int, int)? onProgress,
  }) async {
    uploads++;
    onStage(MediaUploadStage.uploading);
    onProgress?.call(1, 2);
    await Future.any([gate.future, cancelToken.whenCancel]);
    if (cancelToken.isCancelled) {
      throw ApiError(message: 'Photo upload was cancelled.');
    }
    return 101;
  }
}

double? _ringValue(WidgetTester tester) => tester
    .widget<CircularProgressIndicator>(
      find.descendant(
        of: find.byKey(const ValueKey('chat-upload-ring')),
        matching: find.byType(CircularProgressIndicator),
      ),
    )
    .value;

Finder _inBubbles(Finder matching) =>
    find.descendant(of: find.byType(ChatMessageBubble), matching: matching);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('fixture');
  });

  testWidgets(
    'text send shows muted "Sending…" under the bubble, keeps the send button usable and sends in order',
    (tester) async {
      final repo = QueuedSendRepo();
      await tester.pumpWidget(
        harness(
          ConversationScreen(
            conversation: conversation,
            repository: repo,
            currentUserId: 'self',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'first');
      await tester.pump();
      await tester.tap(find.byTooltip('Send message'));
      await tester.pump();

      expect(find.text('Sending…'), findsOneWidget);
      final label = tester.widget<Text>(find.text('Sending…'));
      expect(label.style?.color, Colors.white54);
      expect(label.style?.fontSize, AppSizes.chatStatusFont);
      expect(_renderedSize(tester, 'Sending…'), AppSizes.chatStatusFont);
      expect(_inBubbles(find.byType(CupertinoActivityIndicator)), findsNothing);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).readOnly,
        isFalse,
      );

      // A second message can be typed and sent while the first is in flight.
      await tester.enterText(find.byType(TextField), 'second');
      await tester.pump();
      final send = tester.widget<IconButton>(
        find.descendant(
          of: find.byType(ChatSendButton),
          matching: find.byType(IconButton),
        ),
      );
      expect(send.onPressed, isNotNull);
      await tester.tap(find.byTooltip('Send message'));
      await tester.pump();
      expect(find.text('Sending…'), findsNWidgets(2));
      expect(repo.texts, ['first']); // Queued: one request at a time.

      repo.confirm(0);
      await tester.pumpAndSettle();
      expect(repo.texts, ['first', 'second']);
      expect(find.text('Sending…'), findsOneWidget);

      repo.confirm(1);
      await tester.pumpAndSettle();
      expect(find.text('Sending…'), findsNothing);
      expect(find.text('Failed to send. Tap to retry.'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('failed text send turns "Sending…" into the retry prompt', (
    tester,
  ) async {
    final repo = QueuedSendRepo();
    await tester.pumpWidget(
      harness(
        ConversationScreen(
          conversation: conversation,
          repository: repo,
          currentUserId: 'self',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'nope');
    await tester.pump();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pump();
    expect(find.text('Sending…'), findsOneWidget);
    repo.pending.single.completeError(
      ApiError(message: 'Rejected', statusCode: 422),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sending…'), findsNothing);
    expect(find.text('Failed to send. Tap to retry.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final kind in [ChatMessageKind.image, ChatMessageKind.audio]) {
    testWidgets('pending ${kind.name} bubble: "Sending…" then retry prompt', (
      tester,
    ) async {
      var retries = 0;
      final media = ChatMediaSelection(
        png,
        kind == ChatMessageKind.image ? 'fixture.png' : 'recording.m4a',
        kind == ChatMessageKind.image ? 'image/png' : 'audio/mp4',
        kind,
        durationMs: kind == ChatMessageKind.audio ? 1200 : null,
      );
      Widget bubble(bool sending) => harness(
        Scaffold(
          body: ChatPendingMediaBubble(
            media: media,
            sending: sending,
            onRetry: () => retries++,
          ),
        ),
      );
      await tester.pumpWidget(bubble(true));
      await tester.pump();
      expect(find.text('Sending…'), findsOneWidget);
      // Regression (Android): this label used the TextButton theme size.
      expect(_renderedSize(tester, 'Sending…'), AppSizes.chatStatusFont);
      expect(_renderedColor(tester, 'Sending…'), Colors.white54);
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Failed to send. Tap to retry.'), findsNothing);

      await tester.pumpWidget(bubble(false));
      await tester.pump();
      expect(find.text('Sending…'), findsNothing);
      expect(
        _renderedSize(tester, 'Failed to send. Tap to retry.'),
        AppSizes.chatStatusFont,
      );
      await tester.tap(find.text('Failed to send. Tap to retry.'));
      expect(retries, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets(
    'while an image uploads the send button has no spinner and still sends text',
    (tester) async {
      final repo = MediaRepositoryFake()..failSecond = false;
      final upload = WaitingImageUpload();
      await tester.pumpWidget(
        harness(
          ConversationScreen(
            conversation: conversation,
            currentUserId: 'self',
            repository: repo,
            mediaUploader: upload,
            pickAttachments: (_) async => [
              XFile.fromData(png, name: 'fixture.png'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Attachments'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Send attachments'));
      await tester.pump();

      expect(find.text('Sending…'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ChatSendButton),
          matching: find.byType(CupertinoActivityIndicator),
        ),
        findsNothing,
      );

      await tester.enterText(find.byType(TextField), 'meanwhile');
      await tester.pump();
      await tester.tap(find.byTooltip('Send message'));
      await tester.pump();
      expect(repo.sends, 1);

      upload.gate.complete();
      await tester.pumpAndSettle();
      expect(repo.sent, [101]);
      expect(find.text('Sending…'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      upload.close();
    },
  );

  for (final kind in [ChatMessageKind.image, ChatMessageKind.audio]) {
    testWidgets('pending ${kind.name} bubble shows an upload ring with X', (
      tester,
    ) async {
      var cancels = 0;
      final media = ChatMediaSelection(
        png,
        kind == ChatMessageKind.image ? 'fixture.png' : 'recording.m4a',
        kind == ChatMessageKind.image ? 'image/png' : 'audio/mp4',
        kind,
      );
      Widget bubble({double? progress, bool cancellable = true}) => harness(
        Scaffold(
          body: ChatPendingMediaBubble(
            media: media,
            sending: true,
            progress: progress,
            onRetry: () {},
            onCancel: cancellable ? () => cancels++ : null,
          ),
        ),
      );
      await tester.pumpWidget(bubble(progress: .4));
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(_ringValue(tester), .4);
      await tester.tap(find.byTooltip('Cancel upload'));
      expect(cancels, 1);

      // No percentage yet: an empty ring around the X.
      await tester.pumpWidget(bubble());
      expect(_ringValue(tester), 0);
      expect(find.byIcon(Icons.close), findsOneWidget);

      await tester.pumpWidget(bubble(cancellable: false));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('chat-upload-ring')),
          matching: find.byType(CupertinoActivityIndicator),
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Cancel upload'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('X on the upload ring cancels and removes the pending image', (
    tester,
  ) async {
    final repo = MediaRepositoryFake()..failSecond = false;
    final upload = CancellableUpload();
    await tester.pumpWidget(
      harness(
        ConversationScreen(
          conversation: conversation,
          currentUserId: 'self',
          repository: repo,
          mediaUploader: upload,
          pickAttachments: (_) async => [
            XFile.fromData(png, name: 'fixture.png'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Attachments'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Send attachments'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(ChatPendingMediaBubble), findsOneWidget);
    expect(_ringValue(tester), .5);
    await tester.tap(find.byTooltip('Cancel upload'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatPendingMediaBubble), findsNothing);
    expect(find.text('Attachment failed. Tap to retry.'), findsNothing);
    expect(repo.sent, isEmpty);
    expect(upload.uploads, 1);

    // A fresh token: the next upload is not pre-cancelled.
    await tester.tap(find.byTooltip('Attachments'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Send attachments'));
    await tester.pump();
    upload.gate.complete();
    await tester.pumpAndSettle();
    expect(upload.uploads, 2);
    expect(repo.sent, [101]);
    expect(find.byType(ChatPendingMediaBubble), findsNothing);
    await tester.pumpWidget(const SizedBox());
    upload.close();
  });
}

/// The size/colour actually painted, after TextButton/theme merging.
TextStyle? _renderedStyle(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text)).text.style;
double? _renderedSize(WidgetTester tester, String text) =>
    _renderedStyle(tester, text)?.fontSize;
Color? _renderedColor(WidgetTester tester, String text) =>
    _renderedStyle(tester, text)?.color;
