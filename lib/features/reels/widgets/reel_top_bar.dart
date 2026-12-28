import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/core/widgets/glass_surface.dart';
import 'package:travibe/features/reels/playback/reel_playback.dart';
import 'package:travibe/l10n/l10n.dart';

/// Overlay above the reels: [leading], [title] and the sound switch, on the
/// Figma top shade.
class ReelTopBar extends StatelessWidget {
  const ReelTopBar({super.key, this.leading, this.title});
  final Widget? leading;
  final String? title;

  /// Below the status bar, without the shade's tail.
  static const double height = 8 + BackButtonWidget.size + 8;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xCC0A0A0A), Color(0x660A0A0A), Color(0x000A0A0A)],
        stops: [.43, .72, 1],
      ),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Row(
          children: [
            leading ?? const SizedBox.square(dimension: BackButtonWidget.size),
            Expanded(
              child: Text(
                title ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
            ),
            const ReelMuteButton(),
          ],
        ),
      ),
    ),
  );
}

/// The app's 44×44 glass circle with any icon.
class ReelGlassButton extends StatelessWidget {
  const ReelGlassButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  /// An SVG under `assets/images/`.
  final String icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    style: IconButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(BackButtonWidget.size),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const CircleBorder(),
    ),
    icon: GlassSurface(
      radius: 999,
      opacity: .65,
      child: SizedBox.square(
        dimension: BackButtonWidget.size,
        child: Center(
          child: SvgPicture.asset(
            'assets/images/$icon',
            width: BackButtonWidget.iconSize,
            height: BackButtonWidget.iconSize,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            excludeFromSemantics: true,
          ),
        ),
      ),
    ),
  );
}

class ReelMuteButton extends StatelessWidget {
  const ReelMuteButton({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: ReelPlayback.muted,
    builder: (context, muted, _) => ReelGlassButton(
      key: const ValueKey('reel-mute'),
      icon: muted ? 'icons/volume-slash.svg' : 'icons/volume-high.svg',
      tooltip: muted ? context.l10n.unmute : context.l10n.mute,
      onTap: () => ReelPlayback.muted.value = !muted,
    ),
  );
}
