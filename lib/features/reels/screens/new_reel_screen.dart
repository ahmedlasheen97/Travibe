import 'package:flutter/material.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/features/reels/data/reel_limits.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/widgets/reel_file_video.dart';
import 'package:travibe/l10n/l10n.dart';

/// Figma "New Reel". "Edit Cover" and "Allow Downloads" wait for the backend
/// (docs/BACKEND_REQUESTS.md). Pops with the [ReelDraft] to upload.
class NewReelScreen extends StatelessWidget {
  const NewReelScreen({super.key, required this.video, required this.caption});
  final ReelDraft video;
  final TextEditingController caption;

  @override
  Widget build(BuildContext context) {
    final box = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: const BorderSide(color: Color(0x66595959)),
    );
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        surfaceTintColor: Colors.transparent,
        leading: const BackButtonWidget(),
        centerTitle: true,
        title: Text(
          context.l10n.newReel,
          style: TextStyle(
            color: Colors.white,
            fontSize: AppSizes.adaptiveFont(18),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 122,
                height: 209,
                color: const Color(0xFF171717),
                child: ReelFileVideo(path: video.path, play: false),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: TextField(
                key: const ValueKey('reel-caption'),
                controller: caption,
                maxLength: ReelLimits.maxCaption,
                minLines: 7,
                maxLines: 7,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppSizes.adaptiveFont(14),
                  height: 24 / 14,
                ),
                decoration: InputDecoration(
                  hintText: context.l10n.writeCaption,
                  hintStyle: TextStyle(
                    color: const Color(0xFFBDBCBB),
                    fontSize: AppSizes.adaptiveFont(14),
                    fontWeight: FontWeight.w500,
                  ),
                  counterStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                  filled: true,
                  fillColor: const Color(0x801F1F1F),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  border: box,
                  enabledBorder: box,
                  focusedBorder: box,
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0A0A0A),
          border: Border(top: BorderSide(color: Color(0x66595959))),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: FilledButton(
          key: const ValueKey('reel-share-now'),
          onPressed: () =>
              Navigator.of(context).pop(video.withCaption(caption.text.trim())),
          style: FilledButton.styleFrom(
            backgroundColor: DarkColors.primaryColor,
            foregroundColor: DarkColors.whiteColor,
            minimumSize: const Size.fromHeight(48),
            textStyle: TextStyle(
              fontSize: AppSizes.adaptiveFont(18),
              fontWeight: FontWeight.w500,
            ),
          ),
          child: Text(context.l10n.shareNow),
        ),
      ),
    );
  }
}
