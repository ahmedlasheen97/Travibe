import 'package:flutter/widgets.dart';

/// Mirrors [child] in Arabic, gestures included, for widgets that only know
/// left-to-right (package sliders, plain icons). Wrap text inside it in
/// another [MirrorInRtl.back] so it stays readable.
class MirrorInRtl extends StatelessWidget {
  const MirrorInRtl({super.key, required this.child}) : direction = null;

  /// Undoes the mirroring for [child]; [direction] is the one outside.
  const MirrorInRtl.back({
    super.key,
    required TextDirection this.direction,
    required this.child,
  });

  final TextDirection? direction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final outside = direction ?? Directionality.of(context);
    if (outside == TextDirection.ltr) return child;
    return Transform.flip(
      flipX: true,
      child: Directionality(
        textDirection: direction ?? TextDirection.ltr,
        child: child,
      ),
    );
  }
}
