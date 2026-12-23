import 'package:flutter/material.dart';
import 'package:travibe/core/media/media_gallery_viewer.dart';
import 'package:travibe/core/media/media_saver.dart';
import 'package:travibe/features/chats/data/chat_image_saver.dart';
import 'package:travibe/features/chats/screens/chat_image_viewer.dart';

/// A post's media in the same full-screen viewer chat uses; videos play with
/// chat's player.
abstract final class PostImageViewer {
  /// Opens [urls] at [index]. [heroTags] (same length as [urls]) match the
  /// card's [Hero]s so the tapped image flies into the viewer. [videoUrls]
  /// (same length) marks videos: [urls] then holds their thumbnails.
  static Future<void> open(
    BuildContext context, {
    required List<String> urls,
    required int index,
    List<Object>? heroTags,
    List<String?>? videoUrls,
    MediaSaver? saver,
  }) {
    GalleryItem? item(int i) {
      final image = Uri.tryParse(urls[i]);
      final video = videoUrls != null && i < videoUrls.length
          ? videoUrls[i]
          : null;
      if (video != null) {
        final uri = Uri.tryParse(video);
        return uri == null
            ? null
            : GalleryItem(url: uri, isVideo: true, thumbnail: image);
      }
      return image == null
          ? null
          : GalleryItem(url: image, heroTag: heroTags?[i]);
    }

    final items = [for (var i = 0; i < urls.length; i++) ?item(i)];
    if (items.isEmpty) return Future.value();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        settings: const RouteSettings(name: 'post-media'),
        opaque: false,
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 250),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => MediaGalleryViewer(
          items: items,
          initialIndex: index.clamp(0, items.length - 1),
          saver: saver,
          createSaver: ChatImageSaver.new,
          videoBuilder: ChatImageViewer.videoBuilder,
        ),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }
}
