import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/media/app_image_cache.dart';
import 'package:travibe/core/media/media_saver.dart';
import 'package:travibe/core/permissions/permission_flow.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/core/widgets/swipe_down_dismiss.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/l10n/l10n.dart';

/// One page of a [MediaGalleryViewer].
class GalleryItem {
  const GalleryItem({
    required this.url,
    this.isVideo = false,
    this.thumbnail,
    this.heroTag,
  });
  final Uri url;
  final bool isVideo;
  final Uri? thumbnail;

  /// Matches the [Hero] around the tapped thumbnail, so the image flies in.
  final Object? heroTag;

  /// Only HTTPS media without credentials is ever loaded or saved.
  bool get isSafe =>
      url.scheme == 'https' && url.host.isNotEmpty && url.userInfo.isEmpty;
}

typedef GalleryVideoBuilder =
    Widget Function(
      BuildContext context,
      GalleryItem item,
      double width,
      double maxHeight,
    );

/// Full-screen media gallery shared by chat and posts: swipe between
/// [items] (starting at [initialIndex]), pinch to zoom, swipe down to close,
/// thumbnails, and Save to gallery.
class MediaGalleryViewer extends StatefulWidget {
  const MediaGalleryViewer({
    super.key,
    required this.items,
    required this.createSaver,
    this.initialIndex = 0,
    this.saver,
    this.videoBuilder,
  });

  final List<GalleryItem> items;
  final int initialIndex;

  /// Injected saver (tests); the viewer never disposes it.
  final MediaSaver? saver;

  /// Builds the saver when [saver] is null; the viewer disposes it.
  final MediaSaver Function() createSaver;

  /// Plays a video page; video items are skipped when null.
  final GalleryVideoBuilder? videoBuilder;

  @override
  State<MediaGalleryViewer> createState() => _MediaGalleryViewerState();
}

class _MediaGalleryViewerState extends State<MediaGalleryViewer> {
  final _preferences = PreferencesManager();
  late final int _session;
  late final MediaSaver _saver = widget.saver ?? widget.createSaver();
  bool _ownsSaver = false;
  CancelToken? _cancel;
  bool _saving = false;
  late final List<GalleryItem> _media;
  late final PageController _pages;
  int _index = 0;
  final _thumbnails = ScrollController();
  final _zooms = <int, TransformationController>{};
  bool _zoomed = false;

  TransformationController _zoomFor(int index) => _zooms.putIfAbsent(
    index,
    () => TransformationController()..addListener(_zoomChanged),
  );

  // Swipe-down closes only while the current image is not zoomed, so
  // panning a zoomed image wins the gesture.
  void _zoomChanged() {
    final zoomed = (_zooms[_index]?.value.getMaxScaleOnAxis() ?? 1) > 1.01;
    if (zoomed != _zoomed && mounted) setState(() => _zoomed = zoomed);
  }

  Duration get _animation => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 220);

  void _select(int index) {
    setState(() => _index = index);
    _zoomChanged();
    if (_thumbnails.hasClients) {
      final target =
          (index * 64 - _thumbnails.position.viewportDimension / 2 + 28).clamp(
            0.0,
            _thumbnails.position.maxScrollExtent,
          );
      _thumbnails.animateTo(
        target,
        duration: _animation,
        curve: Curves.easeOut,
      );
    }
  }

  Uri get _url => _media[_index].url;
  bool get _video => _media[_index].isVideo;
  bool get _active =>
      mounted &&
      _preferences.hasSession &&
      _session == _preferences.sessionRevision;

  @override
  void initState() {
    super.initState();
    _ownsSaver = widget.saver == null;
    _session = _preferences.sessionRevision;
    _media = widget.items
        .where((m) => m.isSafe && (!m.isVideo || widget.videoBuilder != null))
        .toList();
    // Keep the tapped page selected even if earlier items were dropped.
    final tapped = widget.items.isEmpty
        ? null
        : widget.items[widget.initialIndex.clamp(0, widget.items.length - 1)];
    final kept = tapped == null ? -1 : _media.indexOf(tapped);
    _index = kept >= 0 ? kept : 0;
    _pages = PageController(initialPage: _index);
    _preferences.addListener(_changed);
  }

  void _changed() {
    if (!_active) {
      _cancel?.cancel();
      if (mounted) setState(() {});
    }
  }

  Future<void> _save() async {
    if (!_active || _saving || _media.isEmpty) return;
    setState(() => _saving = true);
    final cancel = _cancel = CancelToken();
    try {
      final video = _video;
      if (video) {
        await _saver.saveVideo(_url, cancel: cancel, isActive: () => _active);
      } else {
        await _saver.save(_url, cancel: cancel, isActive: () => _active);
      }
      if (mounted && _active) {
        TravibeToast.show(
          context,
          TravibeToastData.success(
            video
                ? context.l10n.videoSavedGallery
                : context.l10n.imageSavedGallery,
          ),
        );
      }
    } catch (error) {
      if (!mounted || !_active) return;
      if (await PermissionFlow.handleError(context, error)) return;
      if (!mounted || !_active) return;
      TravibeToast.show(
        context,
        TravibeToastData.error(
          context.l10n.unableSaveImageCheckConnectionAvailable,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _preferences.removeListener(_changed);
    _cancel?.cancel();
    _pages.dispose();
    _thumbnails.dispose();
    for (final zoom in _zooms.values) {
      zoom.dispose();
    }
    if (_ownsSaver) _saver.dispose();
    super.dispose();
  }

  Widget _page(BuildContext context, int index) {
    final item = _media[index];
    if (item.isVideo) {
      final size = MediaQuery.sizeOf(context);
      return Center(
        child: index == _index
            ? widget.videoBuilder!(
                context,
                item,
                size.width,
                (size.height - MediaQuery.paddingOf(context).vertical - 180)
                    .clamp(60.0, double.infinity),
              )
            : const SizedBox(),
      );
    }
    Widget image = Image(
      image: appNetworkImage(item.url.toString()),
      fit: BoxFit.contain,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : const AppActivityIndicator(),
      errorBuilder: (_, _, _) => Text(context.l10n.imageUnavailable),
    );
    if (item.heroTag != null) image = Hero(tag: item.heroTag!, child: image);
    return InteractiveViewer(
      transformationController: _zoomFor(index),
      minScale: .5,
      maxScale: 5,
      child: Center(child: image),
    );
  }

  Widget _thumbnail(int index) {
    final item = _media[index];
    return InkWell(
      key: ValueKey('media-thumbnail-$index'),
      onTap: () => _pages.animateToPage(
        index,
        duration: _animation,
        curve: Curves.easeOut,
      ),
      child: Container(
        width: 56,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _index == index
                ? DarkColors.primaryColor
                : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: item.isVideo && item.thumbnail == null
              ? const ColoredBox(
                  color: Color(0xFF232323),
                  child: Icon(Icons.play_arrow, color: Colors.white),
                )
              : Image(
                  image: appNetworkImage(
                    (item.thumbnail ?? item.url).toString(),
                  ),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.image_not_supported_outlined,
                    color: Colors.white54,
                  ),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            top: 68,
            bottom: _media.length > 1 ? 96 : 0,
            child: SwipeDownDismiss(
              enabled: !_zoomed,
              onDismiss: () => Navigator.of(context).maybePop(),
              child: !_active
                  ? Center(child: Text(context.l10n.signInAgainViewImage))
                  : _media.isEmpty
                  ? Center(child: Text(context.l10n.imageUnavailable))
                  : PageView.builder(
                      key: const ValueKey('media-gallery-pages'),
                      controller: _pages,
                      itemCount: _media.length,
                      onPageChanged: _select,
                      itemBuilder: _page,
                    ),
            ),
          ),
          Positioned(
            top: 22,
            left: 72,
            right: 72,
            child: Text(
              context.l10n.media,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (_active && _media.length > 1)
            Positioned(
              bottom: 12,
              left: 16,
              right: 16,
              child: SizedBox(
                height: 64,
                child: ListView.separated(
                  controller: _thumbnails,
                  scrollDirection: Axis.horizontal,
                  itemCount: _media.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) => _thumbnail(index),
                ),
              ),
            ),
          const PositionedDirectional(
            top: 12,
            start: 16,
            child: BackButtonWidget.close(),
          ),
          if (_media.isNotEmpty)
            PositionedDirectional(
              top: 12,
              end: 16,
              child: IconButton.filled(
                tooltip: _video
                    ? context.l10n.saveVideoGallery
                    : context.l10n.saveImageGallery,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xCC202020),
                  minimumSize: const Size.square(44),
                ),
                onPressed: _active && !_saving ? _save : null,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: AppActivityIndicator(),
                      )
                    : const Icon(Icons.download_rounded, color: Colors.white),
              ),
            ),
        ],
      ),
    ),
  );
}
