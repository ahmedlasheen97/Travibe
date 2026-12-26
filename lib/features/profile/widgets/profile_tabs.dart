import 'package:flutter/material.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/l10n/l10n.dart';

/// Figma order. Saved is on my own profile only.
enum ProfileTab { posts, reels, about, saved }

class ProfileTabs extends StatelessWidget {
  final ProfileTab selected;
  final ValueChanged<ProfileTab> onTabSelected;
  final bool showSaved;

  const ProfileTabs({
    super.key,
    required this.selected,
    required this.onTabSelected,
    this.showSaved = true,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labels = {
      ProfileTab.posts: l10n.postsTab,
      ProfileTab.reels: l10n.tabReels,
      ProfileTab.about: l10n.about,
      if (showSaved) ProfileTab.saved: l10n.savedTab,
    };
    // Four tabs do not fit narrow screens with enlarged text.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        children: [
          for (final MapEntry(key: tab, value: label) in labels.entries) ...[
            if (tab != ProfileTab.posts) SizedBox(width: AppSizes.w24),
            _tabItem(label, tab),
          ],
        ],
      ),
    );
  }

  Widget _tabItem(String title, ProfileTab tab) {
    final isSelected = selected == tab;
    return InkWell(
      onTap: () => onTabSelected(tab),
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
