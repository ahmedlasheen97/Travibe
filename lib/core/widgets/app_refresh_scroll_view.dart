import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/l10n/l10n.dart';

/// The app's one pull-to-refresh list: pulling slides the content down, and a
/// large [AppSpinner] fills in and then spins in the gap above it. It refreshes
/// at [triggerDistance], before the finger lifts.
class AppRefreshScrollView extends StatelessWidget {
  const AppRefreshScrollView({
    super.key,
    required this.onRefresh,
    required this.slivers,
    this.refreshing = false,
    this.retap,
    this.label,
    this.controller,
    this.keyboardDismissBehavior,
  });

  final Future<void> Function() onRefresh;
  final List<Widget> slivers;

  /// Opens the gap without a pull, for screens that also refresh when their tab
  /// is tapped again.
  final bool refreshing;

  /// Scrolls to the top, where the gap is, when the tab is tapped again.
  final Listenable? retap;

  /// For screen readers; "Refreshing" by default.
  final String? label;
  final ScrollController? controller;
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior;

  static const double gap = 60, triggerDistance = 100;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: controller,
    keyboardDismissBehavior: keyboardDismissBehavior,
    // Bounces on Android too: a clamping list can't be pulled down.
    physics: const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    ),
    slivers: [
      _RefreshSliver(
        onRefresh: onRefresh,
        refreshing: refreshing,
        retap: retap,
        label: label,
      ),
      ...slivers,
    ],
  );
}

class _RefreshSliver extends StatefulWidget {
  const _RefreshSliver({
    required this.onRefresh,
    required this.refreshing,
    required this.retap,
    required this.label,
  });
  final Future<void> Function() onRefresh;
  final bool refreshing;
  final Listenable? retap;
  final String? label;

  @override
  State<_RefreshSliver> createState() => _RefreshSliverState();
}

class _RefreshSliverState extends State<_RefreshSliver> {
  /// A pull started this refresh, so its own gap shows it.
  bool _pulled = false;

  /// The gap for a refresh without a pull, until it has closed again.
  late bool _gap = widget.refreshing;

  @override
  void initState() {
    super.initState();
    widget.retap?.addListener(_scrollToTop);
  }

  @override
  void didUpdateWidget(_RefreshSliver old) {
    super.didUpdateWidget(old);
    if (old.retap != widget.retap) {
      old.retap?.removeListener(_scrollToTop);
      widget.retap?.addListener(_scrollToTop);
    }
    if (widget.refreshing && !_pulled) _gap = true;
  }

  @override
  void dispose() {
    widget.retap?.removeListener(_scrollToTop);
    super.dispose();
  }

  void _scrollToTop() {
    final position = Scrollable.of(context).position;
    if (position.pixels <= 0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(0);
    } else {
      position.animateTo(
        0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// After the frame that closes the gap, so the content doesn't jump by what
  /// was left of it.
  void _closed() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && !widget.refreshing) setState(() => _gap = false);
  });

  Future<void> _refresh() async {
    _pulled = true;
    try {
      await widget.onRefresh();
    } finally {
      _pulled = false;
    }
  }

  @override
  Widget build(BuildContext context) => _gap
      ? _GapSliver(
          child: AppRefreshGap(
            open: widget.refreshing,
            label: widget.label,
            onClosed: _closed,
          ),
        )
      : CupertinoSliverRefreshControl(
          refreshTriggerPullDistance: AppRefreshScrollView.triggerDistance,
          refreshIndicatorExtent: AppRefreshScrollView.gap,
          onRefresh: _refresh,
          builder: (context, mode, pulled, trigger, _) {
            final progress = (pulled / trigger).clamp(0.0, 1.0);
            return Center(
              child: switch (mode) {
                RefreshIndicatorMode.inactive => const SizedBox.shrink(),
                RefreshIndicatorMode.drag => _spinner(
                  context,
                  widget.label,
                  progress: progress,
                ),
                RefreshIndicatorMode.done => Opacity(
                  opacity: progress,
                  child: _spinner(context, widget.label),
                ),
                _ => _spinner(context, widget.label),
              },
            );
          },
        );
}

Widget _spinner(BuildContext context, String? label, {double? progress}) =>
    AppSpinner(
      key: appRefreshSpinnerKey,
      large: true,
      label: label ?? context.l10n.refreshing,
      progress: progress,
    );

/// The gap of a refresh that no overscroll holds open.
class AppRefreshGap extends StatelessWidget {
  const AppRefreshGap({
    super.key,
    required this.open,
    this.label,
    this.onClosed,
  });
  final bool open;
  final String? label;
  final VoidCallback? onClosed;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: open ? AppRefreshScrollView.gap : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250),
    curve: Curves.easeOutCubic,
    onEnd: open ? null : onClosed,
    builder: (context, height, _) => SizedBox(
      height: height,
      child: height == 0
          ? null
          : ClipRect(
              child: OverflowBox(
                maxHeight: AppRefreshScrollView.gap,
                child: Center(child: _spinner(context, label)),
              ),
            ),
    ),
  );
}

/// Opens and closes above the visible content without moving it, unless the
/// list is at its top.
class _GapSliver extends SingleChildRenderObjectWidget {
  const _GapSliver({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGapSliver();
}

class _RenderGapSliver extends RenderSliverToBoxAdapter {
  double _extent = 0;

  @override
  void performLayout() {
    super.performLayout();
    final change = geometry!.scrollExtent - _extent;
    _extent = geometry!.scrollExtent;
    final offset = constraints.scrollOffset;
    if (change == 0 || offset <= 0) return;
    geometry = SliverGeometry(
      scrollOffsetCorrection: math.max(change, -offset),
    );
  }
}
