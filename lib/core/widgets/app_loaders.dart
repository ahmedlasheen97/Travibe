import 'package:flutter/cupertino.dart' hide RefreshCallback;
import 'package:flutter/material.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/l10n/l10n.dart';

/// The color of every loading indicator in the app. Determinate rings and bars
/// get it from `darkTheme.progressIndicatorTheme`.
const Color appLoaderColor = DarkColors.whiteColor;

/// The app's one spinner, in two sizes: small for buttons, rows and "load
/// more", [large] for whole pages, media and pull-to-refresh.
class AppSpinner extends StatelessWidget {
  const AppSpinner({super.key, this.large = false, this.label, this.progress});

  static const double smallRadius = 10, largeRadius = 15;

  final bool large;

  /// For screen readers; "Loading" by default.
  final String? label;

  /// 0..1 while a pull reveals it; null spins.
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final radius = large ? largeRadius : smallRadius;
    return Semantics(
      label: label ?? context.l10n.commonLoading,
      liveRegion: progress == null,
      excludeSemantics: true,
      child: switch (progress) {
        final progress? => CupertinoActivityIndicator.partiallyRevealed(
          radius: radius,
          progress: progress,
          color: appLoaderColor,
        ),
        null => CupertinoActivityIndicator(
          radius: radius,
          animating: !MediaQuery.disableAnimationsOf(context),
          color: appLoaderColor,
        ),
      },
    );
  }
}

/// The app's one pull-to-refresh: a large [AppSpinner] that floats over the top
/// of [child], fills in with the pull and spins until the refresh ends. It
/// takes no space, and touches pass through it.
class AppRefreshIndicator extends StatefulWidget {
  const AppRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.refreshing,
    this.topOffset = 0,
    this.label,
    this.notificationPredicate = defaultScrollNotificationPredicate,
  });

  final RefreshCallback onRefresh;
  final Widget child;

  /// Whether to spin, for screens that also refresh without a pull (their tab
  /// tapped again). Null: spins while [onRefresh] runs.
  final bool? refreshing;

  /// Space above the spinner, for a header that [child] runs under.
  final double topOffset;

  /// For screen readers; "Refreshing" by default.
  final String? label;
  final ScrollNotificationPredicate notificationPredicate;

  static const spinnerKey = ValueKey('app-refresh-spinner');

  @override
  State<AppRefreshIndicator> createState() => _AppRefreshIndicatorState();
}

class _AppRefreshIndicatorState extends State<AppRefreshIndicator> {
  RefreshIndicatorStatus? _status;
  double _pulled = 0, _progress = 0;
  bool _running = false;

  bool get _pulling =>
      _status == RefreshIndicatorStatus.drag ||
      _status == RefreshIndicatorStatus.armed;

  Future<void> _refresh() async {
    setState(() => _running = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  void _statusChanged(RefreshIndicatorStatus? status) => setState(() {
    if (status == RefreshIndicatorStatus.drag) _pulled = _progress = 0;
    _status = status;
  });

  /// Follows the distance [RefreshIndicator] measures but does not share.
  bool _onScroll(ScrollNotification event) {
    if (!_pulling || !widget.notificationPredicate(event)) return false;
    final delta = switch (event) {
      ScrollUpdateNotification(:final scrollDelta?) => scrollDelta,
      OverscrollNotification(:final overscroll) => overscroll,
      _ => 0.0,
    };
    if (delta == 0) return false;
    _pulled -= delta;
    // A bouncing list refreshes once armed, a clamping one after the full
    // distance (a quarter of the viewport).
    final bouncing = event is ScrollUpdateNotification;
    final progress = bouncing && _status == RefreshIndicatorStatus.armed
        ? 1.0
        : (_pulled /
                  (event.metrics.viewportDimension *
                      (bouncing ? 1 / 6 : 1 / 4)))
              .clamp(0.0, 1.0);
    if (progress != _progress) setState(() => _progress = progress);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final spinning =
        (widget.refreshing ?? _running) ||
        _status == RefreshIndicatorStatus.snap;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: RefreshIndicator.noSpinner(
            onRefresh: _refresh,
            onStatusChange: _statusChanged,
            notificationPredicate: widget.notificationPredicate,
            child: widget.child,
          ),
        ),
        if (spinning || _pulling && _progress > 0)
          Positioned(
            top: widget.topOffset,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: AppSpinner(
                  key: AppRefreshIndicator.spinnerKey,
                  large: true,
                  label: widget.label ?? context.l10n.refreshing,
                  progress: spinning ? null : _progress,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// [AppSpinner] in the gap a [CupertinoSliverRefreshControl] opens.
Widget pushedRefreshBuilder(
  BuildContext context,
  RefreshIndicatorMode mode,
  double pulledExtent,
  double triggerDistance,
  double indicatorExtent,
) {
  final progress = (pulledExtent / triggerDistance).clamp(0.0, 1.0);
  AppSpinner spinner({double? progress}) => AppSpinner(
    key: AppRefreshIndicator.spinnerKey,
    large: true,
    label: context.l10n.refreshing,
    progress: progress,
  );
  return Center(
    child: switch (mode) {
      RefreshIndicatorMode.inactive => const SizedBox.shrink(),
      RefreshIndicatorMode.drag => spinner(progress: progress),
      RefreshIndicatorMode.done => Opacity(opacity: progress, child: spinner()),
      _ => spinner(),
    },
  );
}
