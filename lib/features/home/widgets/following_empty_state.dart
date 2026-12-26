import 'package:flutter/material.dart';
import 'package:travibe/core/theme/app_font.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/l10n/l10n.dart';

class FollowingEmptyState extends StatelessWidget {
  final VoidCallback onExplorePeople;

  const FollowingEmptyState({super.key, required this.onExplorePeople});

  /// Own vertical padding.
  static const inset = 24.0;

  /// Tabs → illustration on the empty Following tab.
  static const topGap = 40.0;

  @override
  Widget build(BuildContext context) {
    // Centered horizontally only; the parent decides the vertical spot.
    return Center(
      heightFactor: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: inset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/home/image 50.png',
              width: 119,
              height: 121,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.dontFollowAnyoneYet,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontFamilyFallback: appFontFallback,
                decoration: TextDecoration.none,
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.followPeopleSeeTheirStoriesAdventures,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 14,
                height: 24 / 14,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 197,
              child: CustomButton(
                title: context.l10n.explorePeople,
                onPressed: onExplorePeople,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
