import 'package:flutter/material.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/widgets/skeleton.dart';
import 'package:travibe/l10n/l10n.dart';

/// A reel that is still loading, laid out like [ReelPage].
class ReelSkeleton extends StatelessWidget {
  const ReelSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.commonLoading,
    child: ColoredBox(
      color: Colors.black,
      child: SkeletonShimmer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            PositionedDirectional(
              start: AppSizes.adaptiveWidth(20),
              end: AppSizes.adaptiveWidth(78),
              bottom: AppSizes.adaptiveHeight(24),
              child: const Column(
                key: ValueKey('reel-skeleton-details'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SkeletonBone(width: 40, height: 40, radius: 20),
                      SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBone(width: 120, height: 14),
                          SizedBox(height: 8),
                          SkeletonBone(width: 56, height: 10),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  SkeletonBone(height: 14),
                ],
              ),
            ),
            PositionedDirectional(
              end: AppSizes.adaptiveWidth(14),
              bottom: AppSizes.adaptiveHeight(16),
              child: SizedBox(
                key: const ValueKey('reel-skeleton-actions'),
                width: 48,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 5; i++)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: AppSizes.adaptiveHeight(12),
                        ),
                        child: const SkeletonBone(
                          width: 28,
                          height: 28,
                          radius: 14,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
