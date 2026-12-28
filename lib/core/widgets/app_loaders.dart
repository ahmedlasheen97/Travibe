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

/// [RefreshIndicator] with a white spinner.
class AppRefreshIndicator extends StatelessWidget {
  const AppRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.displacement = 40,
    this.edgeOffset = 0,
    this.notificationPredicate = defaultScrollNotificationPredicate,
  });

  final RefreshCallback onRefresh;
  final Widget child;
  final double displacement, edgeOffset;
  final ScrollNotificationPredicate notificationPredicate;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    displacement: displacement,
    edgeOffset: edgeOffset,
    notificationPredicate: notificationPredicate,
    color: appLoaderColor,
    child: child,
  );
}
