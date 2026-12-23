import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import '../cubit/call_cubit.dart';
import 'call_host.dart';
import 'call_timer.dart';

/// "Tap to return" bar under the status bar, above every screen of the app
/// while a call is live and its screen is closed.
class CallBannerFrame extends StatelessWidget {
  const CallBannerFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final host = CallScope.maybeOf(context);
    if (host == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: host.bannerVisible,
      child: child,
      builder: (context, visible, child) {
        final media = MediaQuery.of(context);
        final top = media.padding.top;
        final height = visible ? AppSizes.adaptiveHeight(40) : 0.0;
        // The same tree either way, so the app below keeps its state.
        return Column(
          children: [
            if (visible)
              ColoredBox(
                color: DarkColors.backgroundColor,
                child: SizedBox(height: top, width: double.infinity),
              ),
            if (visible)
              _Banner(height: height, onTap: () => unawaited(host.resume())),
            Expanded(
              key: const ValueKey('call-banner-app'),
              child: MediaQuery(
                data: visible
                    ? media
                          .removePadding(removeTop: true)
                          .removeViewPadding(removeTop: true)
                          .copyWith(
                            size: Size(
                              media.size.width,
                              media.size.height - top - height,
                            ),
                          )
                    : media,
                child: child!,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.height, required this.onTap});
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    key: const ValueKey('call-banner'),
    color: DarkColors.primaryColor,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Center(
          child: BlocBuilder<CallCubit, CallState>(
            builder: (context, state) => switch (state) {
              CallLive(phase: CallPhase.active, :final connectedAt?) =>
                CallTimer(
                  since: connectedAt,
                  builder: (_, elapsed) =>
                      _text('Ongoing call · $elapsed · Tap to return'),
                ),
              CallLive(phase: CallPhase.active || CallPhase.rejoinable) =>
                _text('Ongoing call · Tap to return'),
              CallLive(phase: CallPhase.incoming) => _text(
                'Tap to return to call - Calling you...',
              ),
              CallLive(phase: CallPhase.connecting) => _text(
                'Tap to return to call - Connecting...',
              ),
              _ => _text('Tap to return to call - Ringing...'),
            },
          ),
        ),
      ),
    ),
  );

  Widget _text(String value) => Text(
    value,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      color: Colors.white,
      fontSize: AppSizes.adaptiveFont(16),
      fontWeight: FontWeight.w500,
    ),
  );
}
