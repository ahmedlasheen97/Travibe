import 'package:flutter/material.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/options_sheet.dart';
import 'package:travibe/l10n/l10n.dart';

enum CreateOption { post, reel }

/// What "+" creates.
class CreateOptionsSheet extends StatelessWidget {
  const CreateOptionsSheet({super.key});

  static Future<CreateOption?> show(BuildContext context) =>
      showOptionsSheet<CreateOption>(
        context,
        builder: (_) => const CreateOptionsSheet(),
      );

  @override
  Widget build(BuildContext context) => OptionsSheetBody(
    children: [
      for (final (option, icon, label) in [
        (CreateOption.post, 'icons/gallery-add.svg', context.l10n.postNoun),
        (CreateOption.reel, 'home/reels.svg', context.l10n.reelNoun),
      ])
        OptionSheetTile(
          key: ValueKey('create-${option.name}'),
          icon: optionSvg('assets/images/$icon', tint: DarkColors.whiteColor),
          label: label,
          onTap: () => Navigator.pop(context, option),
        ),
    ],
  );
}
