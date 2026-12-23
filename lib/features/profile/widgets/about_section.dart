import 'package:travibe/core/constants/app_sizes.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/limited_chip_wrap.dart';

class AboutSection extends StatelessWidget {
  final String title;
  final Widget child;

  const AboutSection({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.ph20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: AppSizes.sp15,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: AppSizes.h8),
          child,
        ],
      ),
    );
  }
}

/// Profile chips. With [limitTitle] set, at most two lines show and a "+N"
/// chip opens a sheet (titled [limitTitle]) with every item.
class ChipsRow extends StatelessWidget {
  final List<String> items;
  final String? limitTitle;

  const ChipsRow({super.key, required this.items, this.limitTitle});

  @override
  Widget build(BuildContext context) {
    final title = limitTitle;
    if (title == null) {
      return Wrap(
        spacing: AppSizes.w8,
        runSpacing: AppSizes.h8,
        children: [for (final item in items) ProfileChip(label: item)],
      );
    }
    Widget chip(BuildContext context, String label) =>
        ProfileChip(label: label);
    return LimitedChipWrap(
      items: items,
      spacing: AppSizes.w8,
      runSpacing: AppSizes.h8,
      chipBuilder: chip,
      chipWidth: ProfileChip.widthOf,
      onOverflowTap: () => showAllChipsSheet(
        context,
        title: title,
        items: items,
        chipBuilder: chip,
        spacing: AppSizes.w8,
        runSpacing: AppSizes.h8,
      ),
    );
  }
}

/// One profile About chip (languages, interests, travel style).
class ProfileChip extends StatelessWidget {
  const ProfileChip({super.key, required this.label});
  final String label;

  static TextStyle get _style =>
      TextStyle(color: DarkColors.whiteColor, fontSize: AppSizes.sp13);

  static double widthOf(BuildContext context, String label) => measureChipLabel(
    context,
    label,
    _style,
    horizontalChrome: AppSizes.pw14 * 2,
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: AppSizes.pw14,
      vertical: AppSizes.ph8,
    ),
    decoration: BoxDecoration(
      color: const Color(0xFF8361DA).withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(AppSizes.r20),
    ),
    child: Text(label, style: _style),
  );
}
