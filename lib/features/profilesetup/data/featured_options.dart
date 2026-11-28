import 'package:travibe/features/profilesetup/data/reference_item.dart';

// Figma's profile-setup options, by server slug. The server catalog stays the
// source: a featured slug it doesn't return is skipped.

const featuredLanguageSlugs = [
  'english',
  'arabic',
  'french',
  'german',
  'portuguese',
  'korean',
];

const featuredInterestSlugs = [
  'hiking',
  'photography',
  'beach',
  'culture',
  'adventure',
  'road_trips',
  'food',
  'nature',
  'camping',
  'history',
  'nightlife',
  'luxury',
];

/// Travel-style card artwork in Figma order. Only these styles are offered
/// for now; others appear only when already saved on the profile.
const travelStyleArtwork = {
  'solo_traveler': 'assets/images/profile/avatar1.png',
  'group_traveler': 'assets/images/profile/avatar2.png',
  'couple_escapes': 'assets/images/profile/avatar3.png',
  'family_traveler': 'assets/images/profile/avatar5.png',
  'backpacker': 'assets/images/profile/avatar6.png',
  'adventure_seeker': 'assets/images/profile/avatar7.png',
  'leisure_traveler': 'assets/images/profile/avatar8.png',
  'digital_nomad': 'assets/images/profile/avatar4.png',
};

/// Featured slugs per catalog, and whether the rest sit behind "Show More"
/// (languages, interests) or stay hidden (travel styles).
({List<String> featured, bool expandable}) featuredOptions(
  ReferenceKind kind,
) => switch (kind) {
  ReferenceKind.languages => (
    featured: featuredLanguageSlugs,
    expandable: true,
  ),
  ReferenceKind.interests => (
    featured: featuredInterestSlugs,
    expandable: true,
  ),
  ReferenceKind.travelStyles => (
    featured: travelStyleArtwork.keys.toList(),
    expandable: false,
  ),
};

/// Splits catalog [slugs] for display. [shown]: the featured slugs the
/// catalog has (featured order), then [pinned] ones outside that set
/// (catalog order) so saved choices stay visible. [more]: everything else,
/// in catalog order.
({List<String> shown, List<String> more}) splitFeatured(
  List<String> slugs,
  List<String> featured, {
  Set<String> pinned = const {},
}) {
  final available = slugs.toSet();
  final top = [
    for (final slug in featured)
      if (available.contains(slug)) slug,
  ];
  final featuredSet = featured.toSet();
  final extra = [
    for (final slug in slugs)
      if (!featuredSet.contains(slug) && pinned.contains(slug)) slug,
  ];
  final shown = [...top, ...extra];
  final shownSet = shown.toSet();
  return (
    shown: shown,
    more: [
      for (final slug in slugs)
        if (!shownSet.contains(slug)) slug,
    ],
  );
}
