import 'package:flutter/material.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/limited_chip_wrap.dart';

/// Shared selection chip (Figma, Profile Setup step 2): dark fill, thin grey
/// border, white text; orange fill and border when selected. Used by Profile
/// Setup, Edit Profile and Buddies filters so every chip matches.
class TravibeChoiceChip extends StatelessWidget {
  const TravibeChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
  });
  final String label;
  final bool selected;

  /// Null makes the chip read-only (e.g. Edit Profile summaries).
  final VoidCallback? onTap;

  static const fill = Color(0xFF141414);
  static const border = Color(0xFF2A2A2A);

  static TextStyle _style(bool selected) => TextStyle(
    color: Colors.white,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
  );

  /// Drawn width of a chip showing [label] (padding and border included).
  static double widthOf(
    BuildContext context,
    String label, {
    bool selected = false,
  }) => measureChipLabel(
    context,
    label,
    _style(selected),
    horizontalChrome: 16 * 2 + 1 * 2,
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? DarkColors.primaryColor : fill,
          border: Border.all(
            color: selected ? DarkColors.primaryColor : border,
          ),
          borderRadius: BorderRadius.circular(50),
        ),
        child: Text(label, style: _style(selected)),
      ),
    ),
  );
}
