import 'dart:async';

import 'package:flutter/material.dart';
import 'package:travibe/core/updates/app_updater.dart';
import 'package:travibe/core/updates/play_updates.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/calls/cubit/call_cubit.dart';
import 'package:travibe/l10n/l10n.dart';

/// Offers Google Play updates once Home is open, and shows "Update ready" in
/// Root's toast slot. Draws nothing itself. Silent during a call.
class AppUpdateHost extends StatefulWidget {
  const AppUpdateHost({
    super.key,
    required this.toasts,
    required this.calls,
    this.play,
    this.clock,
  });
  final TravibeToastController toasts;

  /// Null where there are no calls (tests).
  final CallCubit? calls;
  final PlayUpdates? play;
  final DateTime Function()? clock;

  static const toastKey = 'app-update';

  @override
  State<AppUpdateHost> createState() => _AppUpdateHostState();
}

class _AppUpdateHostState extends State<AppUpdateHost> {
  late final AppUpdater _updater;
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<CallState>? _calls;

  bool get _inCall => widget.calls?.state is CallLive;

  bool get _foreground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  @override
  void initState() {
    super.initState();
    _updater = AppUpdater(
      play: widget.play,
      clock: widget.clock,
      canShow: () => mounted && _foreground && !_inCall,
    )..ready.addListener(_showReady);
    _lifecycle = AppLifecycleListener(onResume: _check);
    _listenToCalls();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() => unawaited(_updater.check());

  void _listenToCalls() {
    unawaited(_calls?.cancel() ?? Future<void>.value());
    _calls = widget.calls?.stream.listen((_) {
      _showReady();
      _check();
    });
  }

  @override
  void didUpdateWidget(AppUpdateHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.calls, widget.calls)) _listenToCalls();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The language may have changed.
    context.l10n;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showReady());
  }

  void _showReady() {
    if (!mounted) return;
    final show = _updater.ready.value && !_inCall;
    if (!show && !widget.toasts.hasSticky(AppUpdateHost.toastKey)) return;
    widget.toasts.setSticky(
      AppUpdateHost.toastKey,
      show
          ? TravibeToastData.info(
              context.l10n.updateReady,
              actionLabel: context.l10n.updateRestart,
              onAction: () => unawaited(_updater.restart()),
            )
          : null,
    );
  }

  @override
  void dispose() {
    unawaited(_calls?.cancel() ?? Future<void>.value());
    _lifecycle.dispose();
    _updater.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
