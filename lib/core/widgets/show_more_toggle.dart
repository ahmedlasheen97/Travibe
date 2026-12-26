import 'package:flutter/material.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/l10n/l10n.dart';

/// Orange "Show More" / "Show Less" text button with a chevron, as in the
/// Buddies filters and the profile option lists.
class ShowMoreToggle extends StatelessWidget {
  const ShowMoreToggle({
    super.key,
    required this.expanded,
    required this.onPressed,
  });
  final bool expanded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    iconAlignment: IconAlignment.end,
    style: TextButton.styleFrom(
      foregroundColor: DarkColors.primaryColor,
      textStyle: Theme.of(context).textTheme.labelLarge!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
      ),
      padding: EdgeInsets.zero,
    ),
    onPressed: onPressed,
    label: Text(expanded ? context.l10n.showLess : context.l10n.showMore),
    icon: Icon(expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
  );
}
