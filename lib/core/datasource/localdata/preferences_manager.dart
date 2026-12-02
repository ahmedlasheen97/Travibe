import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/constants/app_languages.dart';
import 'package:travibe/core/datasource/localdata/secure_storage_manager.dart';
import 'package:travibe/features/stories/data/story_style.dart';

class PreferencesManager extends ChangeNotifier {
  static final PreferencesManager _instance = PreferencesManager._internal();
  factory PreferencesManager() {
    return _instance;
  }
  PreferencesManager._internal();

  late SharedPreferences _preferences;
  final SecureStorageManager _secure = SecureStorageManager();

  /// Last token a session revision was issued for; change detection only.
  /// The token itself lives in [SecureStorageManager].
  String? _sessionToken;
  int _sessionRevision = 0;
  int get sessionRevision => _sessionRevision;
  bool get hasSession => _secure.accessToken?.isNotEmpty == true;

  /// Current token; identifies the account owning per-session caches.
  String? get sessionToken => _secure.accessToken;
  final ValueNotifier<String> language = ValueNotifier('en');
  final ValueNotifier<String?> currency = ValueNotifier(null);

  /// Home stories row shape (Settings → Story Style); saved on this device.
  final ValueNotifier<StoryStyle> storyStyle = ValueNotifier(
    StoryStyle.fallback,
  );

  void _setSession(String? token) {
    if (_sessionToken == token) return;
    _sessionToken = token;
    currency.value = null;
    _sessionRevision++;
    notifyListeners();
  }

  /// Legacy SharedPreferences token key; migrated to secure storage by init().
  final String _token = '_token';

  /// Set on first launch. iOS deletes it with the app while the Keychain
  /// survives, so a missing flag means "fresh install": wipe old secrets.
  static const firstRunKey = 'first_run_completed';
  final String _languageKey = 'selected_language';
  final String _currencyKey = 'selected_currency';
  static const onboardingCompletedKey = 'onboarding_completed';
  static const pushDeviceRecordsKey = 'push_device_records_v1';
  static const notificationSoftAskPrefix = 'notification_soft_ask_';

  /// Device-wide display preference; kept across logout.
  static const storyStyleKey = 'story_style';

  /// Per-account "Delete for me" message IDs (`ChatHiddenMessages`); kept on
  /// logout so they stay hidden when the same account signs back in.
  static const chatHiddenMessagesPrefix = 'chat_hidden_messages_';

  bool get onboardingCompleted =>
      _preferences.getBool(onboardingCompletedKey) ?? false;

  Future<void> completeOnboarding() async {
    if (!await _preferences.setBool(onboardingCompletedKey, true)) {
      throw StateError('Unable to save onboarding completion.');
    }
  }

  Future<void> init() async {
    _preferences = await SharedPreferences.getInstance();
    if (_preferences.getBool(firstRunKey) != true) {
      await _secure.clear();
      await _preferences.setBool(firstRunKey, true);
    }
    await _secure.init();
    await _migrateLegacyToken();
    _setSession(_secure.accessToken);
    // A saved language the app can't run in (Arabic during the MVP) is English.
    language.value = effectiveAppLanguage(_preferences.getString(_languageKey));
    currency.value = _preferences.getString(_currencyKey);
    storyStyle.value = StoryStyle.parse(_preferences.getString(storyStyleKey));
  }

  /// Moves a pre-update SharedPreferences token into secure storage, deleting
  /// the plain copy only once the secure write succeeded.
  Future<void> _migrateLegacyToken() async {
    final legacy = _preferences.getString(_token);
    if (legacy == null) return;
    if (legacy.isNotEmpty && _secure.accessToken == null) {
      if (!await _secure.saveAccessToken(legacy)) return;
    }
    await _preferences.remove(_token);
  }

  Future<void> saveStoryStyle(StoryStyle style) async {
    storyStyle.value = style;
    await _preferences.setString(storyStyleKey, style.name);
  }

  Future<void> saveToken(String token) async {
    await _saveToken(token);
  }

  Future<bool> _saveToken(String token) async {
    // Account currency must not follow a replacement token. App language is
    // retained until the new account confirms its locale via saveUserPresentation.
    final currencyReset = _sessionToken != token
        ? _preferences.remove(_currencyKey)
        : Future.value(true);
    final tokenWrite = _secure.saveAccessToken(token);
    _setSession(token);
    final results = await Future.wait([currencyReset, tokenWrite]);
    return results.last;
  }

  Future<String?> getToken() async {
    return _secure.accessToken;
  }

  Future<void> saveLanguage(String code) async {
    code = effectiveAppLanguage(code);
    language.value = code;
    await _preferences.setString(_languageKey, code);
  }

  String getLanguage() {
    return language.value;
  }

  Future<void> saveCurrency(String? code) async {
    currency.value = code;
    if (code == null) {
      await _preferences.remove(_currencyKey);
      return;
    }
    await _preferences.setString(_currencyKey, code);
  }

  String getCurrency() {
    return currency.value ?? 'EGP';
  }

  /// Apply only a confirmed current account's presentation preferences. Writes
  /// start together before yielding; a later clear/session switch resets them.
  Future<void> saveUserPresentation({
    required String locale,
    required String? currency,
    required int expectedSession,
  }) async {
    if (expectedSession != sessionRevision || !hasSession) return;
    locale = effectiveAppLanguage(locale);
    final writes = [
      _preferences.setString(_languageKey, locale),
      currency == null
          ? _preferences.remove(_currencyKey)
          : _preferences.setString(_currencyKey, currency),
    ];
    language.value = locale;
    if (expectedSession == sessionRevision && hasSession) {
      this.currency.value = currency;
    }
    await Future.wait(writes);
  }

  Future<bool> setString(String key, String value) async {
    if (key == _token) {
      return _saveToken(value);
    }
    return await _preferences.setString(key, value);
  }

  Future<bool> setBool(String key, bool value) async {
    return await _preferences.setBool(key, value);
  }

  String? getString(String key) {
    return _preferences.getString(key);
  }

  bool? getBool(String key) {
    return _preferences.getBool(key);
  }

  Future<void> remove(String key) async {
    if (key == _token) {
      _endSession();
      return;
    }
    await _preferences.remove(key);
  }

  static const _setupSkippedPrefix = 'profile_setup_skipped_';

  /// Whether account [userId] chose "Skip for now" in Profile Setup. Kept
  /// across logout so that account is not forced back into setup.
  bool isProfileSetupSkipped(String userId) =>
      _preferences.getBool('$_setupSkippedPrefix$userId') ?? false;

  Future<void> markProfileSetupSkipped(String userId) async {
    await _preferences.setBool('$_setupSkippedPrefix$userId', true);
  }

  /// Remove account-scoped values and every secure secret, retaining app
  /// language, the first-run flag, onboarding,
  /// non-secret push cleanup IDs, per-account setup skips, per-account hidden
  /// chat message IDs and the device-wide notifications soft-ask history.
  /// Removal calls update SharedPreferences' memory synchronously before yielding,
  /// so a later account cannot be cleared by an old session's completion.
  Future<void> clearSession() async {
    final removals = [
      for (final key in _preferences.getKeys())
        if (key != _languageKey &&
            key != onboardingCompletedKey &&
            key != firstRunKey &&
            key != pushDeviceRecordsKey &&
            key != storyStyleKey &&
            !key.startsWith(_setupSkippedPrefix) &&
            !key.startsWith(notificationSoftAskPrefix) &&
            !key.startsWith(chatHiddenMessagesPrefix))
          _preferences.remove(key),
    ];
    _endSession();
    // _setSession is a no-op when already signed out.
    if (!hasSession) currency.value = null;
    await Future.wait(removals);
  }

  Future<void> clear() async {
    final clearing = _preferences.clear();
    language.value = 'en';
    currency.value = null;
    storyStyle.value = StoryStyle.fallback;
    _endSession();
    await clearing;
    // Re-written after the wipe: this install already cleared its Keychain.
    await _preferences.setBool(firstRunKey, true);
  }

  /// Signs out in this frame: the in-memory token is dropped and
  /// [sessionRevision] bumps before returning, so every listener resets now.
  /// The secure-storage delete runs in the background, queued so a login
  /// that follows still writes its token after it.
  void _endSession() {
    unawaited(_secure.clear());
    _setSession(null);
  }
}
