import 'package:flutter/material.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/widgets/skeleton.dart';
import 'package:travibe/l10n/l10n.dart';

/// Presentation-only bones: no placeholder posts enter the repository/cache.
class HomeFeedSkeleton extends StatelessWidget {
  const HomeFeedSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.loadingPosts,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.adaptiveWidth(10),
        AppSizes.adaptiveHeight(16),
        AppSizes.adaptiveWidth(10),
        AppSizes.adaptiveHeight(16),
      ),
      child: Column(
        children: [
          for (var index = 0; index < 2; index++) ...[
            const _PostSkeleton(),
            SizedBox(height: AppSizes.adaptiveHeight(16)),
          ],
        ],
      ),
    ),
  );
}

class HomeStorySkeleton extends StatelessWidget {
  const HomeStorySkeleton({
    super.key,
    required this.avatarDiameter,
    required this.ringDiameter,
    required this.labelStyle,
    this.card,
    this.cardRadius = 0,
    this.frame,
  });
  final double avatarDiameter, ringDiameter;
  final TextStyle labelStyle;

  /// Rectangle story style: card size/radius and the frame around it.
  final Size? card;
  final double cardRadius;
  final Size? frame;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: ringDiameter + AppSizes.adaptiveWidth(8),
    child: SkeletonShimmer(
      child: Column(
        children: [
          if (card case final card?)
            SizedBox.fromSize(
              key: const ValueKey('story-skeleton-ring'),
              size: frame ?? card,
              child: Center(
                child: SkeletonBone(
                  key: const ValueKey('story-skeleton-avatar'),
                  width: card.width,
                  height: card.height,
                  radius: cardRadius,
                ),
              ),
            )
          else
            Container(
              key: const ValueKey('story-skeleton-ring'),
              width: ringDiameter,
              height: ringDiameter,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF292929), width: 2),
              ),
              child: Center(
                child: SkeletonBone(
                  key: const ValueKey('story-skeleton-avatar'),
                  width: avatarDiameter,
                  height: avatarDiameter,
                  radius: avatarDiameter / 2,
                ),
              ),
            ),
          SizedBox(height: AppSizes.adaptiveHeight(6)),
          // Measure the same line box as the real story name, including scaling.
          SizedBox(
            width: AppSizes.adaptiveWidth(48),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(opacity: 0, child: Text(' ', style: labelStyle)),
                SkeletonBone(height: AppSizes.adaptiveHeight(8)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _PostSkeleton extends StatelessWidget {
  const _PostSkeleton();

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(AppSizes.adaptiveWidth(16)),
    decoration: BoxDecoration(
      color: const Color(0xFF141414),
      borderRadius: BorderRadius.circular(AppSizes.adaptiveRadius(20)),
    ),
    child: SkeletonShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBone(
                key: const ValueKey('post-skeleton-avatar'),
                width: AppSizes.adaptiveRadius(40),
                height: AppSizes.adaptiveRadius(40),
                radius: AppSizes.adaptiveRadius(20),
              ),
              SizedBox(width: AppSizes.adaptiveWidth(10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FractionallySizedBox(
                      widthFactor: .65,
                      child: SkeletonBone(
                        key: ValueKey('post-skeleton-author'),
                        height: 14,
                      ),
                    ),
                    SizedBox(height: AppSizes.adaptiveHeight(6)),
                    const FractionallySizedBox(
                      widthFactor: .3,
                      child: SkeletonBone(
                        key: ValueKey('post-skeleton-timestamp'),
                        height: 10,
                      ),
                    ),
                  ],
                ),
              ),
              SkeletonBone(
                width: AppSizes.adaptiveRadius(38),
                height: AppSizes.adaptiveRadius(38),
                radius: AppSizes.adaptiveRadius(20),
              ),
            ],
          ),
          SizedBox(height: AppSizes.adaptiveHeight(20)),
          SkeletonBone(
            key: const ValueKey('post-skeleton-caption'),
            height: AppSizes.adaptiveHeight(12),
          ),
          SizedBox(height: AppSizes.adaptiveHeight(6)),
          FractionallySizedBox(
            widthFactor: .75,
            child: SkeletonBone(height: AppSizes.adaptiveHeight(12)),
          ),
          SizedBox(height: AppSizes.adaptiveHeight(12)),
          SkeletonBone(
            key: const ValueKey('post-skeleton-media'),
            height: AppSizes.adaptiveHeight(220),
            radius: AppSizes.adaptiveRadius(16),
          ),
          const SizedBox(height: 20),
          Row(
            key: const ValueKey('post-skeleton-actions'),
            children: [
              for (var index = 0; index < 3; index++) ...[
                Expanded(
                  child: SkeletonBone(height: AppSizes.adaptiveHeight(28)),
                ),
                SizedBox(width: AppSizes.adaptiveWidth(12)),
              ],
              SkeletonBone(
                width: AppSizes.adaptiveRadius(24),
                height: AppSizes.adaptiveRadius(28),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
