import 'package:travibe/core/constants/app_languages.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/localdata/secure_storage_manager.dart';

/// The token as persisted in the (mock) Keychain/Keystore.
Future<String?> storedToken() =>
    const FlutterSecureStorage().read(key: SecureStorageManager.accessTokenKey);

void main() {
  final preferences = PreferencesManager();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await preferences.init();
  });
  tearDown(() => preferences.clear());

  test(
    'missing onboarding flag is false, completion persists across init',
    () async {
      expect(preferences.onboardingCompleted, false);
      await preferences.completeOnboarding();
      expect(preferences.getBool('onboarding_completed'), true);
      await preferences.init();
      expect(preferences.onboardingCompleted, true);
    },
  );
  test(
    'clearSession preserves only language and onboarding, removes account values',
    () async {
      await preferences.completeOnboarding();
      await preferences.saveLanguage('ar');
      await preferences.saveToken('token');
      await preferences.saveCurrency('AED');
      await preferences.setBool('account_flag', true);
      await preferences.setString('private_history', 'private');
      final before = preferences.sessionRevision;
      await preferences.clearSession();
      expect(preferences.onboardingCompleted, true);
      expect(preferences.language.value, 'ar');
      expect(preferences.getString('selected_language'), 'ar');
      expect(preferences.hasSession, false);
      expect(await preferences.getToken(), isNull);
      expect(preferences.getString('_token'), isNull);
      expect(await storedToken(), isNull);
      expect(preferences.currency.value, isNull);
      expect(preferences.getString('selected_currency'), isNull);
      expect(preferences.getBool('account_flag'), isNull);
      expect(preferences.getString('private_history'), isNull);
      expect(preferences.sessionRevision, before + 1);
    },
    skip: kArabicEnabled ? false : 'Arabic is out of the MVP',
  );
  test(
    'token changes preserve chosen language and reset account currency',
    () async {
      await preferences.saveLanguage('ar');
      await preferences.saveToken('first');
      expect(preferences.language.value, 'ar');
      await preferences.saveCurrency('USD');
      final revision = preferences.sessionRevision;
      var notifications = 0;
      void listener() => notifications++;
      preferences.addListener(listener);
      addTearDown(() => preferences.removeListener(listener));
      await preferences.saveToken('first');
      expect(preferences.sessionRevision, revision);
      expect(preferences.currency.value, 'USD');
      await preferences.setString('_token', 'replacement');
      expect(preferences.sessionRevision, revision + 1);
      expect(notifications, 1);
      expect(preferences.getString('selected_currency'), isNull);
      expect(preferences.language.value, 'ar');
      await preferences.completeOnboarding();
      expect(notifications, 1);
    },
    skip: kArabicEnabled ? false : 'Arabic is out of the MVP',
  );
  test(
    'only current account can apply confirmed locale and currency',
    () async {
      await preferences.saveLanguage('ar');
      await preferences.saveToken('first');
      final first = preferences.sessionRevision;
      await preferences.saveToken('second');
      await preferences.saveUserPresentation(
        locale: 'en',
        currency: 'USD',
        expectedSession: first,
      );
      expect(preferences.language.value, 'ar');
      expect(preferences.currency.value, isNull);
      await preferences.saveUserPresentation(
        locale: 'en',
        currency: 'EUR',
        expectedSession: preferences.sessionRevision,
      );
      expect(preferences.language.value, 'en');
      expect(preferences.currency.value, 'EUR');
    },
    skip: kArabicEnabled ? false : 'Arabic is out of the MVP',
  );
  test(
    'late clear completion cannot remove a new session or its currency',
    () async {
      await preferences.saveToken('old');
      final clearing = preferences.clearSession();
      await preferences.saveToken('new');
      await preferences.saveCurrency('EUR');
      await clearing;
      expect(await preferences.getToken(), 'new');
      expect(await storedToken(), 'new');
      expect(preferences.getString('_token'), isNull);
      expect(preferences.getString('selected_currency'), 'EUR');
    },
  );
  test(
    'synchronous session listeners cannot leave an older persisted token',
    () async {
      void replace() {
        if (preferences.hasSession && preferences.sessionToken == 'old') {
          preferences.saveToken('new');
        }
      }

      preferences.addListener(replace);
      addTearDown(() => preferences.removeListener(replace));
      await preferences.saveToken('old');
      expect(await preferences.getToken(), 'new');
      expect(await storedToken(), 'new');
      expect(preferences.getString('_token'), isNull);
    },
  );
  test(
    'replacement login from logout notification survives all old removals',
    () async {
      await preferences.saveToken('old');
      void replace() {
        if (!preferences.hasSession) preferences.saveToken('new');
      }

      preferences.addListener(replace);
      await preferences.clearSession();
      preferences.removeListener(replace);
      expect(await preferences.getToken(), 'new');
      expect(await storedToken(), 'new');
      expect(preferences.getString('_token'), isNull);
    },
  );
  test(
    'full clear still resets onboarding, app language, and currency',
    () async {
      await preferences.completeOnboarding();
      await preferences.saveLanguage('ar');
      await preferences.clear();
      expect(preferences.onboardingCompleted, false);
      expect(preferences.language.value, 'en');
      expect(preferences.currency.value, isNull);
    },
  );

  group('secure token storage', () {
    test(
      'token is written to secure storage, never SharedPreferences',
      () async {
        await preferences.saveToken('secret');
        expect(await storedToken(), 'secret');
        expect(preferences.getString('_token'), isNull);
        expect(SecureStorageManager().accessToken, 'secret');
        expect(preferences.sessionToken, 'secret');
      },
    );

    test('upgrade migrates a SharedPreferences token and deletes it', () async {
      // A pre-update install: token in prefs, no first-run flag, empty Keychain.
      SharedPreferences.setMockInitialValues({'_token': 'legacy'});
      FlutterSecureStorage.setMockInitialValues({});
      final before = preferences.sessionRevision;
      await preferences.init();
      expect(preferences.hasSession, true);
      expect(await preferences.getToken(), 'legacy');
      expect(await storedToken(), 'legacy');
      expect(preferences.getString('_token'), isNull);
      expect(preferences.getBool(PreferencesManager.firstRunKey), true);
      expect(preferences.sessionRevision, greaterThan(before));
    });

    test(
      'fresh install wipes a Keychain token left by a deleted app',
      () async {
        SharedPreferences.setMockInitialValues({});
        FlutterSecureStorage.setMockInitialValues({
          SecureStorageManager.accessTokenKey: 'stale',
        });
        await preferences.init();
        expect(preferences.hasSession, false);
        expect(await preferences.getToken(), isNull);
        expect(await storedToken(), isNull);
        expect(preferences.getBool(PreferencesManager.firstRunKey), true);
      },
    );

    test('relaunch with first-run flag keeps the secure token', () async {
      SharedPreferences.setMockInitialValues({
        PreferencesManager.firstRunKey: true,
      });
      FlutterSecureStorage.setMockInitialValues({
        SecureStorageManager.accessTokenKey: 'kept',
      });
      await preferences.init();
      expect(preferences.hasSession, true);
      expect(await preferences.getToken(), 'kept');
    });

    test('logout clears secure storage and keeps the first-run flag', () async {
      await preferences.saveToken('secret');
      await preferences.clearSession();
      expect(preferences.hasSession, false);
      expect(SecureStorageManager().accessToken, isNull);
      expect(await storedToken(), isNull);
      expect(preferences.getBool(PreferencesManager.firstRunKey), true);
      // A later relaunch must not treat this as a fresh install, and stays out.
      await preferences.init();
      expect(preferences.hasSession, false);
    });

    test('removing the token key clears secure storage', () async {
      await preferences.saveToken('secret');
      await preferences.remove('_token');
      expect(preferences.hasSession, false);
      expect(await storedToken(), isNull);
    });

    test(
      'full clear wipes secure storage and keeps the first-run flag',
      () async {
        await preferences.saveToken('secret');
        await preferences.clear();
        expect(preferences.hasSession, false);
        expect(await storedToken(), isNull);
        expect(preferences.getBool(PreferencesManager.firstRunKey), true);
      },
    );
  });
}
