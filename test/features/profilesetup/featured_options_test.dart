import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/features/profile/data/profile_model.dart';
import 'package:travibe/features/profile/screens/interests_screen.dart';
import 'package:travibe/features/profile/screens/languages_screen.dart';
import 'package:travibe/features/profile/screens/travel_style_screen.dart';
import 'package:travibe/features/profilesetup/data/featured_options.dart';
import 'package:travibe/features/profilesetup/data/reference_item.dart';
import 'package:travibe/features/profilesetup/widgets/step2_languages_interests.dart';

// Live catalogs as of 2026-11-28 (alphabetical by slug, as the server sends).
const liveLanguages = [
  'arabic', 'chinese', 'english', 'french', 'german', 'italian', //
  'japanese', 'korean', 'portuguese', 'russian', 'spanish', 'turkish',
];
const liveInterests = [
  'adventure', 'art', 'beach', 'camping', 'culture', 'diving', 'food', //
  'hiking', 'history', 'luxury', 'nature', 'nightlife', 'photography',
  'road_trips', 'skiing', 'surfing', 'wellness', 'wildlife',
];
const liveTravelStyles = [
  'adventure_seeker', 'backpacker', 'business_traveler', 'couple_escapes', //
  'digital_nomad', 'family_traveler', 'group_traveler', 'leisure_traveler',
  'luxury_traveler', 'slow_traveler', 'solo_traveler', 'weekend_getaway',
];

String label(String slug) => slug
    .split('_')
    .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');

List<ReferenceItem> items(List<String> slugs) => [
  for (final slug in slugs)
    ReferenceItem(
      slug: slug,
      name: label(slug),
      nameEn: label(slug),
      nameAr: label(slug),
    ),
];

List<String> chipOrder(WidgetTester tester, String prefix) {
  final chips = find
      .byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('$prefix-'),
      )
      .evaluate()
      .map((e) => (e.widget.key! as ValueKey<String>).value)
      .map((k) => k.substring(prefix.length + 1))
      .toList();
  return chips;
}

void main() {
  setUp(() {
    ScreenUtil.configure(
      data: const MediaQueryData(size: Size(390, 844)),
      designSize: const Size(390, 844),
      minTextAdapt: false,
      splitScreenMode: false,
    );
  });

  group('splitFeatured', () {
    test('featured order first, missing featured slugs skipped', () {
      final split = splitFeatured(['b', 'z', 'a', 'y'], ['a', 'missing', 'b']);
      expect(split.shown, ['a', 'b']);
      expect(split.more, ['z', 'y']);
    });

    test('pinned slugs outside the featured set join the shown list', () {
      final split = splitFeatured(
        ['b', 'z', 'a', 'y'],
        ['a', 'b'],
        pinned: {'y', 'gone'},
      );
      expect(split.shown, ['a', 'b', 'y']);
      expect(split.more, ['z']);
    });

    test('the live catalogs contain every featured slug', () {
      expect(liveLanguages.toSet().containsAll(featuredLanguageSlugs), isTrue);
      expect(liveInterests.toSet().containsAll(featuredInterestSlugs), isTrue);
      expect(
        liveTravelStyles.toSet().containsAll(travelStyleArtwork.keys),
        isTrue,
      );
      expect(featuredLanguageSlugs, hasLength(6));
      expect(featuredInterestSlugs, hasLength(12));
      expect(travelStyleArtwork, hasLength(8));
    });
  });

  Future<void> showStep2(
    WidgetTester tester, {
    List<String> languages = liveLanguages,
    List<String> initialLanguages = const [],
    List<String> initialInterests = const [],
    void Function(List<String>)? onLanguages,
  }) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var selectedLanguages = initialLanguages;
    var selectedInterests = initialInterests;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Step2LanguagesInterests(
              languageCatalog: ReferenceCatalog(
                status: CatalogStatus.loaded,
                items: items(languages),
              ),
              interestCatalog: ReferenceCatalog(
                status: CatalogStatus.loaded,
                items: items(liveInterests),
              ),
              onRetry: (_) {},
              selectedLanguages: selectedLanguages,
              selectedInterests: selectedInterests,
              onLanguagesChanged: (v) => setState(() {
                selectedLanguages = v;
                onLanguages?.call(v);
              }),
              onInterestsChanged: (v) => setState(() => selectedInterests = v),
              onNext: () {},
              isSaving: false,
            ),
          ),
        ),
      ),
    );
  }

  Finder showMore(int index) => find.text('Show More').at(index);

  testWidgets('setup step 2: featured languages and interests in Figma order, '
      'the rest behind Show More / Show Less', (tester) async {
    await showStep2(tester);
    expect(chipOrder(tester, 'setup-languages'), featuredLanguageSlugs);
    expect(chipOrder(tester, 'setup-interests'), featuredInterestSlugs);
    expect(find.text('Show More'), findsNWidgets(2));
    expect(find.text('Add Another'), findsNothing);
    final toggle = tester.widget<TextButton>(
      find.ancestor(of: showMore(0), matching: find.byType(TextButton)),
    );
    expect(toggle.style!.foregroundColor!.resolve({}), DarkColors.primaryColor);

    await tester.tap(showMore(0));
    await tester.pump();
    expect(chipOrder(tester, 'setup-languages'), [
      ...featuredLanguageSlugs,
      'chinese', 'italian', 'japanese', 'russian', 'spanish', 'turkish', //
    ]);
    expect(find.text('Show Less'), findsOneWidget);
    // Interests stay collapsed independently.
    expect(chipOrder(tester, 'setup-interests'), featuredInterestSlugs);

    await tester.tap(find.text('Show Less'));
    await tester.pump();
    expect(chipOrder(tester, 'setup-languages'), featuredLanguageSlugs);

    await tester.tap(showMore(1));
    await tester.pump();
    expect(chipOrder(tester, 'setup-interests'), [
      ...featuredInterestSlugs,
      'art', 'diving', 'skiing', 'surfing', 'wellness', 'wildlife', //
    ]);
  });

  testWidgets('a language picked under Show More stays visible after Show '
      'Less, chips do not move while open, and the max stays 4', (
    tester,
  ) async {
    var selected = <String>[];
    await showStep2(tester, onLanguages: (v) => selected = v);
    await tester.tap(showMore(0));
    await tester.pump();
    final expanded = chipOrder(tester, 'setup-languages');
    await tester.tap(find.text('Turkish'));
    await tester.pump();
    expect(selected, ['turkish']);
    expect(chipOrder(tester, 'setup-languages'), expanded);
    await tester.tap(find.text('Show Less'));
    await tester.pump();
    expect(chipOrder(tester, 'setup-languages'), [
      ...featuredLanguageSlugs,
      'turkish',
    ]);
    for (final name in ['English', 'Arabic', 'French', 'German']) {
      await tester.tap(find.text(name));
      await tester.pump();
    }
    expect(selected, ['turkish', 'english', 'arabic', 'french']);
  });

  testWidgets('saved options outside the featured set show as selected chips '
      'without expanding; missing featured slugs are skipped', (tester) async {
    await showStep2(
      tester,
      languages: [...liveLanguages]..remove('korean'),
      initialLanguages: const ['japanese'],
      initialInterests: const ['diving'],
    );
    expect(chipOrder(tester, 'setup-languages'), [
      ...featuredLanguageSlugs.where((s) => s != 'korean'),
      'japanese',
    ]);
    expect(chipOrder(tester, 'setup-interests'), [
      ...featuredInterestSlugs,
      'diving',
    ]);
  });

  group('Edit Profile', () {
    List<ProfileReference> refs(List<String> slugs) => [
      for (final slug in slugs) ProfileReference(slug: slug, name: label(slug)),
    ];

    Future<void> show(WidgetTester tester, Widget screen) async {
      tester.view.physicalSize = const Size(390, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: screen));
    }

    testWidgets('languages: featured first, saved extra visible, Show More', (
      tester,
    ) async {
      await show(
        tester,
        LanguagesScreen(
          initiallySelected: const ['spanish'],
          // Edit Profile lists current selections before the catalog.
          options: refs(['spanish', ...liveLanguages]),
        ),
      );
      expect(chipOrder(tester, 'edit-languages'), [
        ...featuredLanguageSlugs,
        'spanish',
      ]);
      await tester.tap(find.text('Show More'));
      await tester.pump();
      expect(chipOrder(tester, 'edit-languages'), [
        ...featuredLanguageSlugs,
        'spanish',
        'chinese', 'italian', 'japanese', 'russian', 'turkish', //
      ]);
      await tester.tap(find.text('Show Less'));
      await tester.pump();
      expect(chipOrder(tester, 'edit-languages'), hasLength(7));
    });

    testWidgets('interests: the 12 featured, then Show More', (tester) async {
      await show(
        tester,
        InterestsScreen(
          initiallySelected: const [],
          options: refs(liveInterests),
        ),
      );
      expect(chipOrder(tester, 'edit-interests'), featuredInterestSlugs);
      expect(find.text('Show More'), findsOneWidget);
    });

    testWidgets('travel styles: only the 8 Figma styles plus saved ones', (
      tester,
    ) async {
      await show(
        tester,
        TravelStyleScreen(
          initiallySelected: const ['slow_traveler'],
          options: refs(liveTravelStyles),
        ),
      );
      expect(chipOrder(tester, 'edit-travelStyles'), [
        ...travelStyleArtwork.keys,
        'slow_traveler',
      ]);
      expect(find.text('Show More'), findsNothing);
      expect(find.text('Business Traveler'), findsNothing);
    });
  });
}
