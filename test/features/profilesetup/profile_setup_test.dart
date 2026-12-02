import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/features/profile/data/profile_model.dart';
import 'package:travibe/core/widgets/travibe_choice_chip.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/features/profilesetup/cubit/profile_setup_cubit.dart';
import 'package:travibe/features/profilesetup/data/profile_setup_repo.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/features/profilesetup/widgets/setup_step_indicator.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/features/profilesetup/data/reference_item.dart';
import 'package:travibe/features/profilesetup/widgets/step3_travel_style.dart';
import 'package:travibe/features/profilesetup/widgets/catalog_status_view.dart';
import 'package:travibe/features/profilesetup/widgets/step2_languages_interests.dart';

Map<String, dynamic> item(String slug, String name, {String? status}) => {
  'slug': slug,
  'name': name,
  'name_en': name,
  'name_ar': 'اسم $name',
  'status': ?status,
};

class FakeApi extends ApiService {
  final catalogs = <String, List<Map<String, dynamic>>>{
    'languages': [
      item('english', 'English', status: 'active'),
      item('arabic', 'Arabic', status: 'active'),
      item('french', 'French', status: 'active'),
      item('german', 'German', status: 'active'),
      item('korean', 'Korean', status: 'active'),
    ],
    'interests': [
      item('hiking', 'Hiking'),
      item('photography', 'Photography'),
      item('beach', 'Beach'),
      item('culture', 'Culture'),
      item('adventure', 'Adventure'),
      item('nightlife', 'Nightlife'),
      item('road_trips', 'Road Trips'),
    ],
    'travel-styles': [
      item('solo_traveler', 'Solo Traveler'),
      item('group_traveler', 'Group Traveler'),
      item('couple_escapes', 'Couple Escapes'),
      item('family_traveler', 'Family Traveler'),
    ],
  };
  final gets = <String>[];
  final patches = <Map<String, dynamic>>[];
  final posts = <String>[];
  ApiError? patchError;
  String? failedCatalog;

  @override
  Future<dynamic> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
  }) async {
    gets.add(endpoint);
    if (endpoint == 'profile/username-availability') {
      return {
        'data': {'username': queryParameters!['username'], 'available': true},
      };
    }
    if (endpoint == 'reference/$failedCatalog') {
      throw ApiError(message: 'Catalog unavailable');
    }
    return {'data': catalogs[endpoint.split('/').last]};
  }

  @override
  Future<dynamic> patch(String endpoint, Map<String, dynamic> data) async {
    expect(endpoint, 'profile/setup');
    if (patchError != null) throw patchError!;
    patches.add(data);
    return {
      'data': {'id': 7},
      'meta': {'profile_completed': false, 'profile_setup_step': 'review'},
    };
  }

  @override
  Future<dynamic> post(String endpoint, Map<String, dynamic> data) async {
    posts.add(endpoint);
    return {
      'data': {},
      'meta': {'profile_completed': true, 'profile_setup_step': 'complete'},
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeApi api;
  late ProfileSetupRepo repo;
  setUp(() {
    api = FakeApi();
    repo = ProfileSetupRepo(apiService: api);
  });

  test(
    'catalog parsing retains canonical keys, localized labels and language status',
    () {
      final values = ReferenceItem.parseCatalog({
        'data': [item('english', 'English', status: 'active')],
      });
      expect(values.single.slug, 'english');
      expect(values.single.label('en'), 'English');
      expect(values.single.label('ar'), 'اسم English');
      expect(values.single.status, 'active');
      expect(ReferenceItem.parseCatalog({'data': []}), isEmpty);
      expect(
        () => ReferenceItem.parseCatalog({
          'data': [
            {'name': 'English'},
          ],
        }),
        throwsA(isA<ApiError>()),
      );
      expect(
        () => ReferenceItem.parseCatalog({'data': 'invalid'}),
        throwsA(isA<ApiError>()),
      );
    },
  );

  test('saves catalog slugs after checking each catalog once', () async {
    await repo.saveSetup(
      languages: ['english'],
      interests: ['photography'],
      travelStyles: ['solo_traveler'],
    );
    expect(api.patches.single, {
      'languages_spoken': ['english'],
      'interests': ['photography'],
      'travel_styles': ['solo_traveler'],
    });
    expect(api.gets, [
      'reference/languages',
      'reference/interests',
      'reference/travel-styles',
    ]);
    // Display labels are not API values.
    for (final call in [
      () => repo.saveSetup(travelStyles: ['Solo Traveler']),
      () => repo.saveSetup(languages: ['English']),
      () => repo.saveSetup(interests: ['Photography']),
    ]) {
      await expectLater(call(), throwsA(isA<ApiError>()));
    }
    await repo.saveSetup(languages: ['korean'], interests: ['road_trips']);
    expect(api.patches.last, {
      'languages_spoken': ['korean'],
      'interests': ['road_trips'],
    });
    expect(api.patches, hasLength(2));
    expect(api.gets, hasLength(3), reason: 'catalogs stay in memory');
  });

  test('limits and duplicate selections cannot reach PATCH', () async {
    await expectLater(
      repo.saveSetup(
        travelStyles: [
          'solo_traveler',
          'group_traveler',
          'couple_escapes',
          'family_traveler',
        ],
      ),
      throwsA(isA<ApiError>()),
    );
    await expectLater(
      repo.saveSetup(languages: List.filled(5, 'english')),
      throwsA(isA<ApiError>()),
    );
    await expectLater(
      repo.saveSetup(interests: List.filled(7, 'photography')),
      throwsA(isA<ApiError>()),
    );
    await expectLater(
      repo.saveSetup(travelStyles: ['solo_traveler', 'solo_traveler']),
      throwsA(isA<ApiError>()),
    );
    expect(api.patches, isEmpty);
  });

  test('repository preserves backend error identity and HTTP status', () async {
    final failure = ApiError(
      message: 'The selected travel_styles.0 is invalid.',
      statusCode: 422,
    );
    api.patchError = failure;
    await expectLater(
      repo.saveSetup(travelStyles: ['solo_traveler']),
      throwsA(same(failure)),
    );
  });

  test(
    'startup loads all three catalogs; selections are their slugs within 4/6/3',
    () async {
      final cubit = ProfileSetupCubit(repo: repo);
      addTearDown(cubit.close);
      await cubit.loadCatalogs();
      expect(api.gets, [
        'reference/languages',
        'reference/interests',
        'reference/travel-styles',
      ]);
      for (final kind in ReferenceKind.values) {
        expect(cubit.state.catalog(kind).status, CatalogStatus.loaded);
      }
      cubit.setTravelStyles(['Solo Traveler']);
      expect(cubit.state.travelStyles, isEmpty);
      cubit.setTravelStyles(['solo_traveler']);
      expect(cubit.state.travelStyles, ['solo_traveler']);
      cubit.setLanguages(['english', 'arabic', 'french', 'german']);
      cubit.setLanguages(['english', 'arabic', 'french', 'german', 'korean']);
      expect(cubit.state.languages, ['english', 'arabic', 'french', 'german']);
      const six = [
        'hiking',
        'photography',
        'beach',
        'culture',
        'adventure',
        'nightlife',
      ];
      cubit.setInterests(six);
      cubit.setInterests([...six, 'road_trips']);
      expect(cubit.state.interests, six);
      cubit.setLanguages(['english']);
      expect(cubit.state.languages, ['english']);
      cubit.setLanguages(['English']);
      cubit.setLanguages(['italian']);
      expect(cubit.state.languages, ['english']);
    },
  );

  test('a catalog that has not loaded cannot be selected from', () async {
    api.failedCatalog = 'languages';
    final cubit = ProfileSetupCubit(repo: repo);
    addTearDown(cubit.close);
    await cubit.loadCatalogs();
    expect(
      cubit.state.catalog(ReferenceKind.languages).status,
      CatalogStatus.failure,
    );
    expect(
      cubit.state.catalog(ReferenceKind.languages).error,
      'Catalog unavailable',
    );
    cubit.setLanguages(['english']);
    expect(cubit.state.languages, isEmpty);
    api.failedCatalog = null;
    await cubit.retryFailedCatalogs();
    expect(
      api.gets.where((path) => path == 'reference/languages'),
      hasLength(2),
    );
    expect(
      api.gets.where((path) => path == 'reference/interests'),
      hasLength(1),
      reason: 'Refresh reloads only the failed catalogs',
    );
    cubit.setLanguages(['english']);
    expect(cubit.state.languages, ['english']);
  });

  group('device catalog cache', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test(
      'a failed request falls back to the last catalog that loaded',
      () async {
        final online = await repo.loadCatalog(ReferenceKind.interests);
        api.failedCatalog = 'interests';
        final offline = await ProfileSetupRepo(
          apiService: api,
        ).loadCatalog(ReferenceKind.interests);
        expect(
          offline.map((item) => item.slug),
          online.map((item) => item.slug),
        );
        expect(offline.first.nameAr, 'اسم Hiking');
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getString(ProfileSetupRepo.cacheKey(ReferenceKind.interests)),
          isNotNull,
        );
      },
    );

    test('without a stored copy the original error surfaces', () async {
      api.failedCatalog = 'languages';
      await expectLater(
        repo.loadCatalog(ReferenceKind.languages),
        throwsA(
          isA<ApiError>().having(
            (e) => e.message,
            'message',
            'Catalog unavailable',
          ),
        ),
      );
    });

    test('a corrupt stored copy is ignored', () async {
      SharedPreferences.setMockInitialValues({
        ProfileSetupRepo.cacheKey(ReferenceKind.languages): '{not json',
      });
      api.failedCatalog = 'languages';
      await expectLater(
        repo.loadCatalog(ReferenceKind.languages),
        throwsA(isA<ApiError>()),
      );
    });
  });

  test(
    'previously saved slugs save without a catalog; new ones need it',
    () async {
      api.failedCatalog = 'languages';
      repo.restoreSelections(
        const ProfileModel(
          id: '7',
          languageSelections: [
            ProfileReference(slug: 'english', name: 'English'),
            ProfileReference(slug: 'korean', name: 'Korean'),
          ],
        ),
      );
      await repo.saveSetup(languages: ['english', 'korean']);
      expect(api.patches.single, {
        'languages_spoken': ['english', 'korean'],
      });
      expect(api.gets, isEmpty);
      await expectLater(
        repo.saveSetup(languages: ['english', 'arabic']),
        throwsA(isA<ApiError>()),
      );
      expect(api.patches, hasLength(1));
    },
  );

  test('unknown slugs, labels and duplicates fail without a PATCH', () async {
    await expectLater(
      repo.saveSetup(languages: ['italian']),
      throwsA(
        isA<ApiError>().having(
          (error) => error.message,
          'message',
          contains('current catalog'),
        ),
      ),
    );
    await expectLater(
      repo.saveSetup(interests: ['Road Trips']),
      throwsA(isA<ApiError>()),
    );
    await expectLater(
      repo.saveSetup(languages: ['english', 'english']),
      throwsA(isA<ApiError>()),
    );
    await expectLater(
      repo.saveSetup(interests: ['photography', 'photography']),
      throwsA(isA<ApiError>()),
    );
    expect(api.patches, isEmpty);
  });

  test(
    'omitted and empty selections retain their serialization behavior',
    () async {
      await repo.saveSetup(fullName: 'Sara');
      expect(api.patches.last, {'full_name': 'Sara'});
      await repo.saveSetup(languages: [], interests: []);
      expect(api.patches.last, {'languages_spoken': [], 'interests': []});
      expect(api.gets, isEmpty);
    },
  );

  test(
    'finish displays clean validation text and retains selections for retry',
    () async {
      final cubit = ProfileSetupCubit(repo: repo);
      addTearDown(cubit.close);
      await cubit.loadCatalogs();
      cubit.setTravelStyles(['solo_traveler']);
      api.patchError = ApiError(
        message: 'Travel style is no longer available.',
        statusCode: 422,
      );
      await cubit.finish();
      expect(cubit.state.status, ProfileSetupStatus.failure);
      expect(cubit.state.errorMessage, 'Travel style is no longer available.');
      expect(cubit.state.errorMessage, isNot(contains('ApiError')));
      expect(cubit.state.travelStyles, ['solo_traveler']);
      expect(api.posts, isEmpty);
    },
  );

  testWidgets('complete setup keeps save then complete ordering', (
    tester,
  ) async {
    final cubit = ProfileSetupCubit(repo: repo);
    addTearDown(cubit.close);
    await cubit.loadCatalogs();
    cubit.fullNameController.text = 'Sara';
    cubit.usernameController.text = 'sara';
    cubit.onUsernameChanged('sara');
    await tester.pump(const Duration(milliseconds: 501));
    await tester.pump();
    expect(cubit.state.usernameStatus, UsernameStatus.available);
    await cubit.saveBasicInfo();
    cubit.setLanguages(['english']);
    cubit.setInterests(['photography']);
    await cubit.saveLanguagesAndInterests();
    cubit.setTravelStyles(['solo_traveler']);
    await cubit.finish();
    expect(cubit.state.status, ProfileSetupStatus.completed);
    expect(api.patches.last, {
      'travel_styles': ['solo_traveler'],
    });
    expect(api.posts, ['profile/setup/complete']);
    expect(api.patches[1], {
      'languages_spoken': ['english'],
      'interests': ['photography'],
    });
    expect(api.gets, [
      'reference/languages',
      'reference/interests',
      'reference/travel-styles',
      'profile/username-availability',
    ]);
  });

  testWidgets(
    'cards preserve order and selected styling while emitting backend slugs',
    (tester) async {
      final values = await repo.loadCatalog(ReferenceKind.travelStyles);
      var selected = <String>[];
      // CustomButton's height scales with the screen width.
      ScreenUtil.configure(
        data: const MediaQueryData(size: Size(390, 844)),
        designSize: const Size(390, 844),
        minTextAdapt: false,
        splitScreenMode: false,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Step3TravelStyle(
                catalog: ReferenceCatalog(
                  status: CatalogStatus.loaded,
                  items: values.reversed.toList(),
                ),
                onRetry: () {},
                selectedTravelStyles: selected,
                onTravelStylesChanged: (value) =>
                    setState(() => selected = value),
                onFinish: () {},
                isSubmitting: false,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Solo Traveler'));
      await tester.pump();
      expect(selected, ['solo_traveler']);
      expect(
        tester.getTopLeft(find.text('Solo Traveler')).dx,
        lessThan(tester.getTopLeft(find.text('Group Traveler')).dx),
      );
      final containers = tester.widgetList<Container>(
        find.ancestor(
          of: find.text('Solo Traveler'),
          matching: find.byType(Container),
        ),
      );
      expect(
        containers.any(
          (container) =>
              container.decoration is BoxDecoration &&
              ((container.decoration! as BoxDecoration).border! as Border)
                      .top
                      .color ==
                  const Color(0xFFE45C10),
        ),
        isTrue,
      );
      await tester.tap(find.text('Solo Traveler'));
      await tester.pump();
      expect(selected, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'catalog status: loading spinner, empty Retry, failure left to the toast',
    (tester) async {
      var retries = 0;
      Future<void> show(ReferenceCatalog catalog) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CatalogStatusView(catalog: catalog, onRetry: () => retries++),
          ),
        ),
      );
      await show(const ReferenceCatalog());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await show(const ReferenceCatalog(status: CatalogStatus.loaded));
      expect(find.text('No options are available right now.'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retries, 1);
      await show(
        const ReferenceCatalog(
          status: CatalogStatus.failure,
          error: 'Catalog unavailable',
        ),
      );
      expect(find.text('Catalog unavailable'), findsNothing);
      expect(find.text('Retry'), findsNothing);
    },
  );

  Future<(List<ReferenceItem>, List<ReferenceItem>)> catalogs() async => (
    await repo.loadCatalog(ReferenceKind.languages),
    await repo.loadCatalog(ReferenceKind.interests),
  );

  testWidgets('step 2 chips come from the catalogs and emit slugs', (
    tester,
  ) async {
    final (languages, interests) =
        await tester.runAsync(catalogs) ??
        (const <ReferenceItem>[], const <ReferenceItem>[]);
    var selectedLanguages = <String>[];
    var selectedInterests = <String>[];
    final retried = <ReferenceKind>[];
    ScreenUtil.configure(
      data: const MediaQueryData(size: Size(390, 844)),
      designSize: const Size(390, 844),
      minTextAdapt: false,
      splitScreenMode: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Step2LanguagesInterests(
              languageCatalog: ReferenceCatalog(
                status: CatalogStatus.loaded,
                items: languages,
              ),
              interestCatalog: const ReferenceCatalog(),
              onRetry: retried.add,
              selectedLanguages: selectedLanguages,
              selectedInterests: selectedInterests,
              onLanguagesChanged: (value) =>
                  setState(() => selectedLanguages = value),
              onInterestsChanged: (value) =>
                  setState(() => selectedInterests = value),
              onNext: () {},
              onSkip: () {},
              isSaving: false,
            ),
          ),
        ),
      ),
    );
    // Every catalog language is a chip; interests are still loading.
    for (final item in languages) {
      expect(find.text(item.nameEn), findsOneWidget);
    }
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Photography'), findsNothing);
    await tester.tap(find.text('Korean'));
    await tester.pump();
    expect(selectedLanguages, ['korean']);
    for (final label in ['English', 'Arabic', 'French', 'German']) {
      await tester.tap(find.text(label));
      await tester.pump();
    }
    expect(selectedLanguages, ['korean', 'english', 'arabic', 'french']);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('You can select up to 4 languages'), findsOneWidget);
    await tester.tap(find.text('Korean'));
    await tester.pump();
    expect(selectedLanguages, ['english', 'arabic', 'french']);
    expect(interests, hasLength(7));
    expect(tester.takeException(), isNull);
  });

  testWidgets('step 2 matches Figma chips, spacing and Skip For Now', (
    tester,
  ) async {
    final (languages, interests) =
        await tester.runAsync(catalogs) ??
        (const <ReferenceItem>[], const <ReferenceItem>[]);
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Step2LanguagesInterests(
            languageCatalog: ReferenceCatalog(
              status: CatalogStatus.loaded,
              items: languages,
            ),
            interestCatalog: ReferenceCatalog(
              status: CatalogStatus.loaded,
              items: interests,
            ),
            onRetry: (_) {},
            selectedLanguages: const ['english'],
            selectedInterests: const ['hiking'],
            onLanguagesChanged: (_) {},
            onInterestsChanged: (_) {},
            onNext: () {},
            onSkip: () {},
            isSaving: false,
          ),
        ),
      ),
    );
    BoxDecoration chip(String label) =>
        tester
                .widget<Container>(
                  find
                      .ancestor(
                        of: find.text(label),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration;
    TextStyle text(String label) =>
        tester.widget<Text>(find.text(label)).style!;

    // Unselected languages and interests: same dark chip, thin grey border,
    // white text.
    for (final label in [languages[1].nameEn, interests.last.nameEn]) {
      expect(chip(label).color, TravibeChoiceChip.fill);
      expect(
        (chip(label).border! as Border).top,
        const BorderSide(color: TravibeChoiceChip.border),
      );
      expect(text(label).color, Colors.white);
      expect(text(label).fontSize, 14);
    }
    // Selected stays orange with white semibold text.
    for (final label in ['English', 'Hiking']) {
      expect(chip(label).color, DarkColors.primaryColor);
      expect(text(label).color, Colors.white);
      expect(text(label).fontWeight, FontWeight.w600);
    }
    // Figma chip height: 8 + 20 + 8 + 2px border.
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('English'),
                  matching: find.byType(Container),
                )
                .first,
          )
          .height,
      38,
    );
    expect(find.text('Add Another'), findsNothing);
    expect(showAddAnotherLanguage, false);

    final interestWrap = tester.getRect(
      find.ancestor(
        of: find.text(interests.last.nameEn),
        matching: find.byType(Wrap),
      ),
    );
    final next = tester.getRect(find.byType(CustomButton));
    expect(next.top - interestWrap.bottom, 40);
    final skip = find.widgetWithText(TextButton, 'Skip For Now');
    expect(tester.getRect(skip).top - next.bottom, 16);
    expect(
      tester.widget<TextButton>(skip).style!.foregroundColor!.resolve({}),
      DarkColors.primaryColor,
    );
  });

  testWidgets('step indicator: equal bars, done and current orange', (
    tester,
  ) async {
    Future<List<Color?>> bars(int current) async {
      await tester.pumpWidget(
        MaterialApp(home: SetupStepIndicator(count: 3, current: current)),
      );
      await tester.pumpAndSettle();
      return [
        for (var i = 0; i < 3; i++)
          (tester
                      .widget<AnimatedContainer>(
                        find.byKey(ValueKey('setup-step-bar-$i')),
                      )
                      .decoration!
                  as BoxDecoration)
              .color,
      ];
    }

    const orange = DarkColors.primaryColor;
    const grey = SetupStepIndicator.upcomingColor;
    expect(await bars(0), [orange, grey, grey]);
    expect(await bars(1), [orange, orange, grey]);
    expect(await bars(2), [orange, orange, orange]);
    for (var i = 0; i < 3; i++) {
      expect(
        tester.getSize(find.byKey(ValueKey('setup-step-bar-$i'))),
        const Size(44, 6),
      );
    }
  });
}
