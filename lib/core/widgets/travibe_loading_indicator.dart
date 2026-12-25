import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:flutter/cupertino.dart';
import 'package:travibe/l10n/l10n.dart';

/// Home's native activity indicator, white like every app loader.
class TravibeLoadingIndicator extends StatelessWidget {
  const TravibeLoadingIndicator({
    super.key,
    this.size = 64,
    this.semanticsLabel,
    this.color,
  }) : assert(size > 0 && size < double.infinity);

  final double size;

  /// Defaults to "Loading".
  final String? semanticsLabel;

  /// Defaults to [appLoaderColor] (white).
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel ?? context.l10n.commonLoading,
    liveRegion: true,
    excludeSemantics: true,
    child: SizedBox.square(
      dimension: size,
      child: Center(
        child: AppActivityIndicator(
          color: color ?? appLoaderColor,
          radius: 15,
          animating: !MediaQuery.disableAnimationsOf(context),
        ),
      ),
    ),
  );
}
