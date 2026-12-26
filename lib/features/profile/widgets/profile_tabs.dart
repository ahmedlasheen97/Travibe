import 'package:flutter/material.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/l10n/l10n.dart';

class ProfileTabs extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final bool showSaved;

  const ProfileTabs({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    this.showSaved = true,
  });

  @override
  Widget build(BuildContext context) {
    final labels = [
      context.l10n.postsTab,
      context.l10n.about,
      context.l10n.savedTab,
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 0; i < (showSaved ? labels.length : 2); i++) ...[
          _tabItem(labels[i], i),
          if (i != (showSaved ? labels.length : 2) - 1)
            SizedBox(width: AppSizes.w24),
        ],
      ],
    );
  }

  Widget _tabItem(String title, int index) {
    final isSelected = selectedIndex == index;
    return InkWell(
      onTap: () => onTabSelected(index),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: AppSizes.sp14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
              color: isSelected ? Colors.white : Colors.white54,
            ),
          ),
          SizedBox(height: AppSizes.h8),
          Container(
            width: AppSizes.w40,
            height: AppSizes.h2,
            color: isSelected ? Colors.white : Colors.transparent,
          ),
        ],
      ),
    );
  }
}
