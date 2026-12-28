import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Home's skeleton look: one slow, dark shimmer over the [SkeletonBone]s in
/// [child].
class SkeletonShimmer extends StatelessWidget {
  const SkeletonShimmer({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: Shimmer.fromColors(
        enabled: !MediaQuery.disableAnimationsOf(context),
        period: const Duration(milliseconds: 1800),
        baseColor: const Color(0xFF232323),
        highlightColor: const Color(0xFF303030),
        child: child,
      ),
    ),
  );
}

class SkeletonBone extends StatelessWidget {
  const SkeletonBone({
    super.key,
    this.width,
    required this.height,
    this.radius = 6,
  });
  final double? width;
  final double height, radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width ?? double.infinity,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFF232323),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
