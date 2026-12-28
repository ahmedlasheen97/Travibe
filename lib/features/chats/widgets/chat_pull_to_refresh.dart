import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/app_refresh_scroll_view.dart';
import 'package:travibe/l10n/l10n.dart';

/// [AppRefreshScrollView] for a reversed (bottom-anchored) chat history, whose
/// visual top is the trailing edge. [builder]'s list must bounce and end with
/// the given gap, which holds it down while the refresh runs.
class ChatPullToRefresh extends StatefulWidget {
  const ChatPullToRefresh({
    super.key,
    required this.onRefresh,
    required this.builder,
  });
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, Widget gap) builder;

  @override
  State<ChatPullToRefresh> createState() => _ChatPullToRefreshState();
}

class _ChatPullToRefreshState extends State<ChatPullToRefresh> {
  double _pulled = 0, _trigger = AppRefreshScrollView.triggerDistance;
  bool _refreshing = false;

  bool _onScroll(ScrollNotification event) {
    final metrics = event.metrics;
    if (event.depth != 0 || metrics.axis != Axis.vertical) return false;
    final over = math.max(
      0.0,
      metrics.axisDirection == AxisDirection.up
          ? metrics.pixels - metrics.maxScrollExtent
          : metrics.minScrollExtent - metrics.pixels,
    );
    // A short chat is only as tall as its messages, and the shorter a list, the
    // harder it resists the pull.
    final trigger = math.min(
      AppRefreshScrollView.triggerDistance,
      metrics.viewportDimension * .35,
    );
    final dragging =
        event is ScrollUpdateNotification && event.dragDetails != null;
    if (dragging && !_refreshing && over >= trigger) {
      _start();
    }
    if (over != _pulled) _update(over, trigger);
    return false;
  }

  void _update(double pulled, double trigger) {
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      // The gap changed the list's height, which scrolls during layout.
      binding.addPostFrameCallback((_) {
        if (mounted) _update(pulled, trigger);
      });
      return;
    }
    setState(() {
      _pulled = pulled;
      _trigger = trigger;
    });
  }

  Future<void> _start() async {
    setState(() => _refreshing = true);
    try {
      await widget.onRefresh();
    } catch (_) {
      /* The refresh owner reports its own errors. */
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_pulled / _trigger).clamp(0.0, 1.0);
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(
        children: [
          widget.builder(context, AppRefreshGap(open: _refreshing)),
          if (!_refreshing && progress > 0)
            Positioned(
              key: const ValueKey('chat-pull-refresh-indicator'),
              top: (AppRefreshScrollView.gap - 2 * AppSpinner.largeRadius) / 2,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: AppSpinner(
                    large: true,
                    label: context.l10n.refreshing,
                    progress: progress,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
