import 'package:flutter/material.dart';
import 'package:travibe/core/media/media_gallery_viewer.dart';
import '../data/chat_models.dart';
import '../widgets/chat_video_message.dart';
import '../data/chat_image_saver.dart';

/// Chat media in the shared [MediaGalleryViewer].
class ChatImageViewer extends StatelessWidget {
  const ChatImageViewer({
    super.key,
    required this.url,
    this.saver,
    this.media = const [],
    this.initialIndex = 0,
  });
  final Uri url;
  final List<ChatMessage> media;

  /// Index into the viewable (non-deleted image/video) items of [media].
  final int initialIndex;
  final ChatImageSaver? saver;

  /// Chat's video page (play/pause and controls); posts use it too.
  static Widget videoBuilder(
    BuildContext context,
    GalleryItem item,
    double width,
    double maxHeight,
  ) => ChatVideoMessage(url: item.url, width: width, maxHeight: maxHeight);

  List<GalleryItem> _items() {
    final items = [
      for (final m in media)
        if (!m.isDeleted &&
            (m.kind == ChatMessageKind.image ||
                m.kind == ChatMessageKind.video) &&
            m.mediaUrl != null)
          GalleryItem(
            url: m.mediaUrl!,
            isVideo: m.kind == ChatMessageKind.video,
            thumbnail: m.thumbnailUrl,
          ),
    ].where((item) => item.isSafe).toList();
    return items.isEmpty ? [GalleryItem(url: url)] : items;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items();
    return MediaGalleryViewer(
      items: items,
      initialIndex: initialIndex.clamp(0, items.length - 1),
      saver: saver,
      createSaver: ChatImageSaver.new,
      videoBuilder: videoBuilder,
    );
  }
}
