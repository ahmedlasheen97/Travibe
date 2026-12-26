import 'package:flutter/material.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/screens/new_reel_screen.dart';
import 'package:travibe/features/reels/widgets/reel_file_video.dart';
import 'package:travibe/l10n/l10n.dart';

/// Figma "add reel", without the sound and editor tools. Pops with the
/// finished [ReelDraft].
class ReelPreviewScreen extends StatefulWidget {
  const ReelPreviewScreen({super.key, required this.video});
  final ReelDraft video;

  @override
  State<ReelPreviewScreen> createState() => _ReelPreviewScreenState();
}

class _ReelPreviewScreenState extends State<ReelPreviewScreen> {
  /// Kept here so going back from the form does not lose the text.
  final _caption = TextEditingController();

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final draft = await Navigator.of(context).push<ReelDraft>(
      MaterialPageRoute(
        builder: (_) => NewReelScreen(video: widget.video, caption: _caption),
      ),
    );
    if (draft != null && mounted) Navigator.of(context).pop(draft);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0A0A0A),
    body: SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ReelFileVideo(path: widget.video.path),
          PositionedDirectional(
            start: 20,
            end: 20,
            top: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const BackButtonWidget(),
                FilledButton(
                  key: const ValueKey('reel-next'),
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: DarkColors.primaryColor,
                    foregroundColor: DarkColors.whiteColor,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: TextStyle(
                      fontSize: AppSizes.adaptiveFont(18),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: Text(context.l10n.commonNext),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
