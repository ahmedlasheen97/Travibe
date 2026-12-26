import 'package:flutter/material.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/options_sheet.dart';
import 'package:travibe/features/home/widgets/post_options_sheet.dart';
import 'package:travibe/features/reels/playback/reel_playback.dart';
import 'package:travibe/l10n/l10n.dart';

/// Figma "my reel menu" / "others reels menu". "Download" is left out until
/// the backend offers a file (docs/BACKEND_REQUESTS.md).
class ReelOptionsSheet extends StatelessWidget {
  const ReelOptionsSheet({
    super.key,
    required this.playback,
    required this.actions,
    this.commentsDisabled = false,
    this.canUnfollow = false,
  });
  final ReelPlayback playback;
  final Set<PostOptionAction> actions;
  final bool commentsDisabled, canUnfollow;

  static Future<PostOptionAction?> show(
    BuildContext context, {
    required ReelPlayback playback,
    required Set<PostOptionAction> actions,
    bool commentsDisabled = false,
    bool canUnfollow = false,
  }) => showOptionsSheet<PostOptionAction>(
    context,
    isScrollControlled: true,
    builder: (_) => ReelOptionsSheet(
      playback: playback,
      actions: actions,
      commentsDisabled: commentsDisabled,
      canUnfollow: canUnfollow,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget row(
      PostOptionAction action,
      String icon,
      String label, {
      bool danger = false,
    }) => OptionSheetTile(
      key: ValueKey('reel-option-${action.name}'),
      icon: optionSvg(
        'assets/images/$icon.svg',
        tint: danger ? DarkColors.dangerColor : DarkColors.greyColor,
      ),
      label: label,
      color: danger ? DarkColors.dangerColor : null,
      onTap: () => Navigator.pop(context, action),
    );
    return OptionsSheetBody(
      children: [
        _SpeedRow(playback: playback),
        if (actions.contains(PostOptionAction.toggleComments))
          row(
            .toggleComments,
            commentsDisabled ? 'icons/message' : 'icons/comments_off',
            commentsDisabled ? l10n.turnOnCommenting : l10n.turnOffCommenting,
          ),
        if (actions.contains(PostOptionAction.copyLink))
          row(.copyLink, 'icons/link-2', l10n.copyLink),
        if (actions.contains(PostOptionAction.deletePost))
          row(.deletePost, 'icons/trash', l10n.deleteReel, danger: true),
        if (actions.contains(PostOptionAction.notInterested))
          row(.notInterested, 'icons/slash', l10n.notInterested),
        if (actions.contains(PostOptionAction.hidePost))
          row(.hidePost, 'onboarding/eye-slash', l10n.hideReel),
        if (actions.contains(PostOptionAction.report))
          row(.report, 'icons/flag', l10n.commonReport),
        if (canUnfollow)
          row(.unfollow, 'icons/user-remove', l10n.commonUnfollow),
        if (actions.contains(PostOptionAction.blockUser))
          row(.blockUser, 'icons/user-remove', l10n.blockUser, danger: true),
      ],
    );
  }
}

class _SpeedRow extends StatelessWidget {
  const _SpeedRow({required this.playback});
  final ReelPlayback playback;

  static String _label(double speed) =>
      '${speed == speed.roundToDouble() ? speed.toInt() : speed}x'.replaceFirst(
        '0.',
        '.',
      );

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: AppSizes.adaptiveWidth(24),
      vertical: AppSizes.adaptiveHeight(8),
    ),
    child: Row(
      children: [
        optionSvg(
          'assets/images/icons/speedometer.svg',
          tint: DarkColors.greyColor,
        ),
        SizedBox(width: AppSizes.adaptiveWidth(8)),
        Expanded(
          child: Text(
            context.l10n.playbackSpeed,
            style: TextStyle(
              color: DarkColors.whiteColor,
              fontSize: AppSizes.adaptiveFont(16),
              height: 1.5,
            ),
          ),
        ),
        ListenableBuilder(
          listenable: playback,
          builder: (context, _) => Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFF484645),
              borderRadius: BorderRadius.circular(50),
            ),
            // Speeds read left to right in both languages.
            child: Row(
              textDirection: TextDirection.ltr,
              children: [
                for (final speed in ReelPlayback.speeds)
                  Semantics(
                    button: true,
                    selected: speed == playback.speed,
                    child: InkWell(
                      key: ValueKey('reel-speed-$speed'),
                      borderRadius: BorderRadius.circular(50),
                      onTap: () => playback.setSpeed(speed),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: speed == playback.speed
                              ? optionsSheetColor
                              : null,
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: Text(
                          _label(speed),
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: DarkColors.whiteColor,
                            fontSize: AppSizes.adaptiveFont(16),
                            height: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
