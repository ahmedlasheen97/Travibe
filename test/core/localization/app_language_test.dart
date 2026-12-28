import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/constants/app_languages.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/notifications/push_notification_service.dart';
import 'package:travibe/core/routing/router_generator.dart';
import 'package:travibe/features/auth/screens/login_screen.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:travibe/features/profile/widgets/language_bottom_sheet.dart';
import 'package:travibe/l10n/app_localizations.dart';
import 'package:travibe/l10n/l10n.dart';
import 'package:travibe/main.dart';

import '../../features/profile/settings_privacy_test.dart'
    show SettingsApi, settingsCubit, settingsUser;
import '../notifications/push_fakes.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final preferences = PreferencesManager();
  setUpAll(() async {
    for (final (family, file) in [
      ('Plus Jakarta Sans', 'PlusJakartaSans-Regular'),
      ('Cairo', 'Cairo-Regular'),
    ]) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$file.ttf'))).load();
    }
  });
  tearDown(() async {
    await preferences.clear();
    binding.platformDispatcher.clearAllTestValues();
  });

  void phone(List<String> codes) {
    final locales = [for (final code in codes) Locale(code)];
    binding.platformDispatcher.localesTestValue = locales;
    binding.platformDispatcher.localeTestValue = locales.first;
  }

  Future<void> start([Map<String, Object> saved = const {}]) async {
    SharedPreferences.setMockInitialValues(saved);
    await preferences.init();
  }

  test('the app runs in English and Arabic, otherwise English', () async {
    await start();
    expect(kAppLanguageCodes, {'en', 'ar'});
    expect(effectiveAppLanguage('ar'), 'ar');
    expect(effectiveAppLanguage('fr'), 'en');
    expect(effectiveAppLanguage(null), 'en');
  });

  group('language on start', () {
    for (final (name, codes, saved, expected) in [
      ('Arabic phone', ['ar'], <String, Object>{}, 'ar'),
      ('English phone', ['en'], <String, Object>{}, 'en'),
      ('unsupported phone language', ['fr'], <String, Object>{}, 'en'),
      (
        'first supported phone language',
        ['fr', 'ar'],
        <String, Object>{},
        'ar',
      ),
      (
        'chosen English stays on an Arabic phone',
        ['ar'],
        <String, Object>{'selected_language': 'en', 'language_chosen': true},
        'en',
      ),
      (
        'chosen Arabic stays on an English phone',
        ['en'],
        <String, Object>{'selected_language': 'ar', 'language_chosen': true},
        'ar',
      ),
      (
        "an older version's saved English was nobody's choice",
        ['ar'],
        <String, Object>{'selected_language': 'en'},
        'ar',
      ),
      (
        "an older version's saved Arabic was a choice",
        ['en'],
        <String, Object>{'selected_language': 'ar'},
        'ar',
      ),
    ]) {
      test(name, () async {
        phone(codes);
        await start(saved);
        expect(preferences.getLanguage(), expected);
        // Call notifications read it from their own isolate.
        expect(await PreferencesManager.activeLanguage(), expected);
      });
    }
  });

  test('a phone language change applies until the user chooses', () async {
    phone(['en']);
    await start();
    phone(['ar']);
    preferences.phoneLanguageChanged();
    expect(preferences.getLanguage(), 'ar');
    await preferences.saveLanguage('en');
    preferences.phoneLanguageChanged();
    expect(preferences.getLanguage(), 'en');
  });

  group('after login', () {
    Future<(SettingsApi, CurrentUserCubit)> login({
      required String account,
      bool? chosen = false,
      String? picked,
      ApiError? failure,
    }) async {
      phone(['ar']);
      await start();
      if (picked != null) await preferences.saveLanguage(picked, pending: true);
      await preferences.saveToken('session');
      final api = SettingsApi()
        ..user = {
          ...settingsUser(),
          'locale': account,
          'locale_chosen': ?chosen,
        }
        ..patchResult = failure;
      final user = settingsCubit(api);
      addTearDown(user.close);
      await user.load();
      await pumpEventQueue();
      return (api, user);
    }

    for (final chosen in [false, null]) {
      test('the phone language is never sent (chosen: $chosen)', () async {
        final (api, user) = await login(account: 'en', chosen: chosen);
        expect(preferences.getLanguage(), 'ar');
        expect(api.patches, isEmpty);
        expect(user.state.profile!.localeChosen, chosen);
        expect(preferences.languageChosen, isFalse);
      });
    }

    for (final (account, chosen) in [
      ('ar', false),
      ('en', false),
      ('en', true),
    ]) {
      test('a pick before login is sent once '
          '(account: $account, chosen: $chosen)', () async {
        final (api, user) = await login(
          account: account,
          chosen: chosen,
          picked: 'ar',
        );
        await user.load();
        await pumpEventQueue();
        expect(api.patches, [
          {'locale': 'ar'},
        ]);
        expect(user.state.profile!.locale, 'ar');
        expect(preferences.getLanguage(), 'ar');
        expect(preferences.languagePickPending, isFalse);
      });
    }

    test('a failed send is silent and retried by the next load', () async {
      final (api, user) = await login(
        account: 'en',
        picked: 'ar',
        failure: ApiError(message: 'Unavailable', statusCode: 503),
      );
      expect(api.patches, hasLength(1));
      expect(user.state.error, isNull);
      expect(user.state.profile, isNotNull);
      expect(preferences.getLanguage(), 'ar');
      expect(preferences.languagePickPending, isTrue);

      api.patchResult = null;
      await user.load();
      await pumpEventQueue();
      expect(api.patches, hasLength(2));
      expect(preferences.languagePickPending, isFalse);
    });

    test("the account's chosen language is applied, not sent", () async {
      final (api, _) = await login(account: 'en', chosen: true);
      expect(preferences.getLanguage(), 'en');
      expect(api.patches, isEmpty);
      // It is a pick, so the phone language no longer applies.
      preferences.phoneLanguageChanged();
      expect(preferences.getLanguage(), 'en');
    });

    test('logout drops an unsent pick', () async {
      final (api, user) = await login(
        account: 'en',
        picked: 'ar',
        failure: ApiError(message: 'Unavailable', statusCode: 503),
      );
      api.patches.clear();
      api.patchResult = null;
      await preferences.clearSession();
      expect(preferences.languagePickPending, isFalse);
      // Neither the next login nor the next start brings it back.
      await preferences.saveToken('other-session');
      await preferences.init();
      await user.load();
      await pumpEventQueue();
      expect(api.patches, isEmpty);
      expect(preferences.getLanguage(), 'ar');
    });
  });

  group('upgrade from a version without the unsent-pick flag', () {
    for (final (name, saved, signedIn, pending) in [
      (
        'a signed-in pick is sent',
        <String, Object>{'selected_language': 'ar', 'language_chosen': true},
        true,
        true,
      ),
      (
        'a signed-out pick is not',
        <String, Object>{'selected_language': 'ar', 'language_chosen': true},
        false,
        false,
      ),
      ('the phone language is not', <String, Object>{}, true, false),
    ]) {
      test(name, () async {
        phone(['ar']);
        await start({
          ...saved,
          'first_run_completed': true,
          if (signedIn) '_token': 'session',
        });
        expect(preferences.hasSession, signedIn);
        expect(preferences.languagePickPending, pending);
      });
    }
  });

  Future<void> pumpApp(WidgetTester tester, String code) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    phone([code]);
    await start({'onboarding_completed': true});
    final currentUser = CurrentUserCubit();
    final router = RouterGenerator.createRouter();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      await currentUser.close();
    });
    await tester.pumpWidget(
      MyApp(
        currentUser: currentUser,
        router: router,
        pushNotifications: PushNotificationService(
          client: FakeMessagingClient()..available = false,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final (code, direction, title) in [
    ('ar', TextDirection.rtl, 'تسجيل الدخول'),
    ('en', TextDirection.ltr, 'Login'),
  ]) {
    testWidgets('a phone in "$code" opens the app in it', (tester) async {
      await pumpApp(tester, code);
      final context = tester.element(find.byType(LoginScreen));
      expect(Localizations.localeOf(context).languageCode, code);
      expect(Directionality.of(context), direction);
      expect(find.text(title), findsWidgets);
    });
  }

  testWidgets('dates and times use 0-9 in Arabic', (tester) async {
    await pumpApp(tester, 'ar');
    final material = MaterialLocalizations.of(
      tester.element(find.byType(LoginScreen)),
    );
    final texts = [
      material.formatMediumDate(DateTime(2026, 12, 25)),
      material.formatTimeOfDay(const TimeOfDay(hour: 16, minute: 5)),
      DateFormat.yMMMd('ar').format(DateTime(2026, 12, 25)),
    ];
    for (final text in texts) {
      expect(text, matches(RegExp('[0-9]')));
      expect(text, isNot(matches(RegExp('[\u0660-\u0669]'))));
    }
  });

  testWidgets('the Language sheet offers both languages', (tester) async {
    await start();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => LanguageBottomSheet.show(context, 'ar'),
            child: const Icon(Icons.language),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(L10n.of('ar').localeName, 'ar');
  });
}
