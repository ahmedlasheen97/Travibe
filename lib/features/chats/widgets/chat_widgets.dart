import 'package:travibe/core/utils/text_direction.dart';
import 'package:travibe/features/calls/widgets/call_chat_widgets.dart';
import 'chat_history_image.dart';
import '../screens/chat_image_viewer.dart';
export 'chat_attachment_menu.dart';
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'chat_loading.dart';
import 'chat_expandable_text.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/utils/formatters.dart';
import 'package:travibe/features/home/widgets/home_user_avatar.dart';
import '../data/chat_models.dart';
import '../cubit/chat_audio_controller.dart';
import 'chat_video_message.dart';
import 'chat_waveform.dart';
import '../data/chat_voice_waveform.dart';
import 'chat_post_card.dart';
import 'chat_reply_preview.dart';
import 'package:travibe/features/shares/screens/open_shared_post.dart';
import 'package:travibe/features/stories/screens/open_shared_story.dart';
import 'package:travibe/l10n/l10n.dart';

class ChatListTile extends StatelessWidget {
  const ChatListTile({
    super.key,
    required this.conversation,
    required this.onTap,
  });
  final ChatConversation conversation;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final item = conversation;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                HomeUserAvatar(
                  url: item.participant.avatarUrl,
                  size: AppSizes.adaptiveRadius(52),
                ),
                if (item.participant.online == true)
                  PositionedDirectional(
                    end: 0,
                    bottom: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: DarkColors.backgroundColor,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.participant.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: item.unread > 0 ? Colors.white : Colors.white60,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  timeAgo(item.lastMessageAt ?? item.updatedAt),
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
                if (item.unread > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Semantics(
                      label: context.l10n.unreadMessages(item.unread),
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 20,
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: DarkColors.primaryColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.unread > 99 ? '99+' : '${item.unread}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ChatsLoadingSkeleton extends StatelessWidget {
  const ChatsLoadingSkeleton({super.key});
  @override
  Widget build(BuildContext context) => ChatSkeleton(
    label: context.l10n.loadingConversations,
    child: Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Bone(width: 108, height: 7),
              Bone(width: 108, height: 7),
            ],
          ),
        ),
        for (var i = 0; i < 8; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Bone.circle(size: AppSizes.adaptiveRadius(52)),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone(width: 108, height: 10),
                      SizedBox(height: 16),
                      Bone(width: 108, height: 7),
                    ],
                  ),
                ),
                const Column(
                  children: [
                    Bone(width: 40, height: 7),
                    SizedBox(height: 12),
                    Bone(width: 28, height: 18),
                  ],
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class ChatVoiceMessage extends StatelessWidget {
  const ChatVoiceMessage({
    super.key,
    this.duration,
    this.progress = 0,
    this.playing = false,
    this.onToggle,
    this.position,
    this.waveform,
    this.outgoing = false,
    this.onSeek,
  });
  final Duration? duration;
  final double progress;
  final bool playing;
  final VoidCallback? onToggle;

  /// Playback position when this message is loaded in the player; the label
  /// then counts down.
  final Duration? position;

  /// Bars to draw; defaults to the stable placeholder for [duration].
  final List<double>? waveform;
  final bool outgoing;
  final ValueChanged<double>? onSeek;

  @override
  Widget build(BuildContext context) {
    final total = duration;
    final at = position;
    final label = total == null
        ? context.l10n.audio
        : at != null && (playing || at > Duration.zero)
        ? formatVoiceClock(total - at)
        : formatVoiceClock(total);
    return SizedBox(
      width: AppSizes.chatVoiceBubbleWidth,
      child: Row(
        children: [
          IconButton(
            tooltip: onToggle == null
                ? context.l10n.voicePlaybackUnavailable
                : playing
                ? context.l10n.pauseVoiceMessage
                : context.l10n.playVoiceMessage,
            onPressed: onToggle,
            style: IconButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size.square(AppSizes.chatVoiceTapTarget),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Container(
              key: const ValueKey('chat-voice-play'),
              width: AppSizes.chatVoiceButtonSize,
              height: AppSizes.chatVoiceButtonSize,
              decoration: const BoxDecoration(
                color: DarkColors.primaryColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: AppSizes.chatVoiceIconSize,
              ),
            ),
          ),
          SizedBox(width: AppSizes.chatVoiceGap / 2),
          Expanded(
            child: ChatWaveform(
              samples:
                  waveform ?? chatPlaceholderWaveform(total?.inMilliseconds),
              progress: progress,
              playedColor: outgoing ? Colors.white : DarkColors.primaryColor,
              idleColor: outgoing ? Colors.white54 : Colors.white,
              onSeek: onSeek,
            ),
          ),
          SizedBox(width: AppSizes.chatVoiceGap),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: AppSizes.chatVoiceTimerFont,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.outgoing,
    this.audio,
    this.deletedMessageIds = const {},
    this.detailsExpanded = false,
    this.onDetailsTap,
    this.onRetry,
    this.onOpenPost,
    this.onOpenStory,
    this.unavailableStoryIds = const {},
    this.now,
    this.replySenderName,
    this.replyOriginal,
    this.onQuoteTap,
  });
  final ChatMessage message;

  /// Name on the quoted box: "You" or the other person. Null shows "Reply".
  final String Function(String senderId)? replySenderName;

  /// The quoted message when it is loaded; gives fresher media previews.
  final ChatMessage? replyOriginal;

  /// Jumps to the quoted message; ignored when the original is deleted.
  final VoidCallback? onQuoteTap;

  /// Opens a story-reply's story; defaults to [openSharedStory].
  final void Function(int storyId)? onOpenStory;

  /// Stories found gone when opened; shown as unavailable before the next
  /// fetch says so.
  final Set<String> unavailableStoryIds;

  /// Time for story-reply expiry; null means [DateTime.now].
  final DateTime? now;

  /// Opens a shared post; defaults to [openSharedPost].
  final void Function(int postId)? onOpenPost;
  final bool outgoing;
  final ChatAudioController? audio;
  final Set<String> deletedMessageIds;
  final bool detailsExpanded;
  final VoidCallback? onDetailsTap, onRetry;
  @override
  Widget build(BuildContext context) => Align(
    // The same sides in every language: mine right, theirs left.
    alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .82,
        ),
        child: Column(
          textDirection: TextDirection.ltr,
          crossAxisAlignment: outgoing
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (message.isStoryReply && !message.isDeleted)
              _storyReplyHeader(context),
            if (message.kind == ChatMessageKind.call && !message.isDeleted)
              ChatCallMessage(
                call: message.call,
                at: message.createdAt,
                outgoing: outgoing,
              )
            else
              GestureDetector(
                onTap: message.delivery == ChatDelivery.failed
                    ? onRetry
                    : onDetailsTap,
                child: Semantics(
                  button: onDetailsTap != null || onRetry != null,
                  label: message.delivery == ChatDelivery.failed
                      ? context.l10n.retryFailedMessage
                      : detailsExpanded
                      ? context.l10n.hideMessageDetails
                      : context.l10n.showMessageDetails,
                  onTap: message.delivery == ChatDelivery.failed
                      ? onRetry
                      : onDetailsTap,
                  child: Container(
                    padding:
                        message.kind == ChatMessageKind.image &&
                            !message.isDeleted
                        ? EdgeInsets.zero
                        : _isPostCard
                        ? EdgeInsets.all(AppSizes.adaptiveWidth(8))
                        : message.kind == ChatMessageKind.audio
                        ? AppSizes.chatVoiceBubblePadding
                        : const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                    decoration: BoxDecoration(
                      color:
                          message.kind == ChatMessageKind.image &&
                              !message.isDeleted
                          ? Colors.transparent
                          // Shared posts use the grey frame in both directions.
                          : outgoing && !_isPostCard
                          ? const Color(0xFF9B3900)
                          : const Color(0xFF2C2C2C),
                      borderRadius: message.kind == ChatMessageKind.audio
                          ? BorderRadius.circular(32)
                          : BorderRadius.only(
                              topLeft: outgoing ? _corner : Radius.zero,
                              topRight: outgoing ? Radius.zero : _corner,
                              bottomLeft: _corner,
                              bottomRight: _corner,
                            ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      textDirection: message.isDeleted
                          ? null
                          : contentDirection(message.text),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (message.replyTo != null && !message.isDeleted)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _quote(),
                          ),
                        if (message.isDeleted)
                          Text(
                            context.l10n.messageDeleted,
                            style: chatCaptionStyle(),
                          )
                        else
                          switch (message.kind) {
                            ChatMessageKind.text => ChatExpandableText(
                              text: message.text,
                              messageId: message.id,
                            ),
                            ChatMessageKind.image => _image(context),
                            ChatMessageKind.audio =>
                              audio == null
                                  ? ChatVoiceMessage(
                                      duration: message.duration,
                                      outgoing: outgoing,
                                    )
                                  : AnimatedBuilder(
                                      animation: audio!,
                                      builder: (_, _) {
                                        final current =
                                            audio!.currentMessageId ==
                                            message.id;
                                        final total =
                                            current &&
                                                audio!.duration > Duration.zero
                                            ? audio!.duration
                                            : message.duration;
                                        return ChatVoiceMessage(
                                          duration: total,
                                          outgoing: outgoing,
                                          playing: current && audio!.playing,
                                          position: current
                                              ? audio!.position
                                              : null,
                                          waveform: chatPlaceholderWaveform(
                                            message.duration?.inMilliseconds,
                                          ),
                                          progress:
                                              current &&
                                                  audio!
                                                          .duration
                                                          .inMilliseconds >
                                                      0
                                              ? audio!.position.inMilliseconds /
                                                    audio!
                                                        .duration
                                                        .inMilliseconds
                                              : 0,
                                          onToggle: message.mediaUrl == null
                                              ? null
                                              : () => audio!.toggle(message),
                                          onSeek: current
                                              ? (f) =>
                                                    audio!.seek(message.id, f)
                                              : null,
                                        );
                                      },
                                    ),
                            ChatMessageKind.video => ChatVideoMessage(
                              url: message.mediaUrl,
                              audio: audio,
                            ),
                            ChatMessageKind.post => ChatPostCard(
                              post: message.sharedPost,
                              onOpen: _postOpener(context),
                            ),
                            ChatMessageKind.call ||
                            ChatMessageKind.unsupported => Text(
                              context.l10n.unsupportedMessage,
                              style: chatCaptionStyle(),
                            ),
                          },
                        if (message.kind == ChatMessageKind.image &&
                            message.text.isNotEmpty &&
                            !message.isDeleted)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              message.text,
                              textDirection: contentDirection(message.text),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: AppSizes.adaptiveFont(15),
                                height: 1.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            if (outgoing && message.delivery == ChatDelivery.sending)
              const ChatSendingLabel()
            else if (message.delivery == ChatDelivery.failed)
              TextButton(
                onPressed: onRetry,
                child: Text(
                  context.l10n.failedSendTapRetry,
                  style: chatStatusStyle(color: Colors.redAccent),
                ),
              ),
            if (_edited && !detailsExpanded)
              Padding(
                key: ValueKey('chat-edited-${message.id}'),
                padding: const EdgeInsets.only(top: 4),
                child: Text(context.l10n.edited, style: chatStatusStyle()),
              ),
            if (detailsExpanded &&
                !message.isDeleted &&
                message.delivery != ChatDelivery.failed &&
                message.delivery != ChatDelivery.sending)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_details(context), style: chatStatusStyle()),
              ),
          ],
        ),
      ),
    ),
  );
  bool get _edited => message.editedAt != null && !message.isDeleted;
  bool get _isPostCard =>
      message.kind == ChatMessageKind.post && !message.isDeleted;

  Widget _quote() {
    final reply = message.replyTo!;
    final deleted =
        reply.isDeleted == true ||
        replyOriginal?.isDeleted == true ||
        deletedMessageIds.contains(reply.id);
    final base = ChatReplyPreview.fromSnapshot(reply, original: replyOriginal);
    final preview = deleted
        ? ChatReplyPreview(
            id: base.id,
            senderId: base.senderId,
            text: base.text,
            deleted: true,
          )
        : base;
    final orange = outgoing && !_isPostCard;
    return ChatReplyQuote(
      key: ValueKey('chat-reply-quote-${message.id}'),
      title:
          replySenderName?.call(preview.senderId) ?? L10n.current.commonReply,
      preview: preview,
      lineColor: orange ? Colors.white : chatReplyAccent,
      titleColor: orange ? Colors.white : chatReplyAccent,
      background: orange
          ? Colors.black.withValues(alpha: .18)
          : Colors.white.withValues(alpha: .08),
      onTap: deleted || preview.id.isEmpty ? null : onQuoteTap,
      absorbTaps: true,
    );
  }

  Radius get _corner => _isPostCard
      ? Radius.circular(AppSizes.adaptiveRadius(24))
      : const Radius.circular(16);

  /// Story-reply header outside the bubble (Figma `chat/story_reply`): a grey
  /// label, then a portrait thumbnail while the story is viewable.
  Widget _storyReplyHeader(BuildContext context) {
    final available =
        message.storyAvailable(now ?? DateTime.now()) &&
        !unavailableStoryIds.contains(message.story!.id);
    final thumbnail = available ? message.story!.thumbnailUrl : null;
    final storyId = available ? int.tryParse(message.story!.id) : null;
    final open = storyId == null || storyId < 1
        ? null
        : () => onOpenStory != null
              ? onOpenStory!(storyId)
              : openSharedStory(context, storyId);
    return Padding(
      key: ValueKey('chat-story-reply-${message.id}'),
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        crossAxisAlignment: outgoing
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            storyReplyLabel(incoming: !outgoing, available: available),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
          if (thumbnail != null) ...[
            const SizedBox(height: 8),
            Semantics(
              button: open != null,
              label: context.l10n.openStory,
              onTap: open,
              excludeSemantics: true,
              child: GestureDetector(
                key: ValueKey('chat-story-thumbnail-${message.id}'),
                behavior: HitTestBehavior.opaque,
                onTap: open,
                // A failed image's own retry tap must not swallow the open;
                // it still retries by itself when back online.
                child: IgnorePointer(
                  child: Container(
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF3A3A3A)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ChatHistoryImage(
                        key: ValueKey(thumbnail),
                        url: thumbnail,
                        aspectRatio: _storyThumbSize.aspectRatio,
                        width: _storyThumbSize.width,
                        maxHeight: _storyThumbSize.height,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static const _storyThumbSize = Size(110, 160);

  VoidCallback? _postOpener(BuildContext context) {
    final id = int.tryParse(message.sharedPost?.id ?? message.postId ?? '');
    if (message.sharedPost == null || id == null || id < 1) return null;
    return () =>
        onOpenPost != null ? onOpenPost!(id) : openSharedPost(context, id);
  }

  Widget _image(BuildContext context) {
    final url = message.mediaUrl;
    if (url == null || url.scheme != 'https' || url.host.isEmpty) {
      return Text(context.l10n.imageUnavailable, style: chatCaptionStyle());
    }
    return Semantics(
      label: context.l10n.imageMessageOpenPreview,
      button: true,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ChatImageViewer(url: url)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260, maxHeight: 360),
            child: ChatHistoryImage(
              key: ValueKey(url),
              url: url,
              aspectRatio:
                  message.mediaWidth != null && message.mediaHeight != null
                  ? message.mediaWidth! / message.mediaHeight!
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  String _details(BuildContext context) {
    final at = message.createdAt?.toLocal();
    final time = at == null
        ? ''
        : MaterialLocalizations.of(
            context,
          ).formatTimeOfDay(TimeOfDay.fromDateTime(at));
    final status = !outgoing
        ? ''
        : message.delivery == ChatDelivery.sending
        ? context.l10n.commonSending
        : message.delivery == ChatDelivery.failed
        ? context.l10n.failed
        : message.readAt != null
        ? context.l10n.seen
        : message.deliveredAt != null
        ? context.l10n.delivered
        : context.l10n.sent;
    return [
      time,
      if (_edited) context.l10n.edited,
      status,
    ].where((part) => part.isNotEmpty).join(' · ');
  }
}

/// Muted status shown under an outgoing message while it is being sent. It
/// occupies the same slot (a [TextButton]) as "Failed to send. Tap to retry."
/// so the bubble does not shift when a send fails.
class ChatSendingLabel extends StatelessWidget {
  const ChatSendingLabel({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    key: const ValueKey('chat-message-sending'),
    onPressed: null,
    child: Text(context.l10n.commonSending, style: chatStatusStyle()),
  );
}

/// Small status line under a bubble ("Sending…", "Failed to send…",
/// delivery details). Always explicit so Material button/theme defaults never
/// change its size on Android.
TextStyle chatStatusStyle({Color color = Colors.white54}) =>
    TextStyle(color: color, fontSize: AppSizes.chatStatusFont, height: 1.3);

/// Muted secondary text inside a bubble (deleted/unavailable placeholders).
TextStyle chatCaptionStyle({Color color = Colors.white60}) =>
    TextStyle(color: color, fontSize: AppSizes.chatCaptionFont);
