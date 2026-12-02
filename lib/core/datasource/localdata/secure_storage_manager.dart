import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keychain (iOS) / Keystore-encrypted (Android) storage for auth secrets only.
/// Everything else stays in [PreferencesManager]'s SharedPreferences.
///
/// The token is loaded into memory by [init] so reads stay synchronous; memory
/// changes immediately and disk writes run in order, so a quick logout→login
/// can never leave the older value on disk.
class SecureStorageManager {
  static final SecureStorageManager _instance =
      SecureStorageManager._internal();
  factory SecureStorageManager() {
    return _instance;
  }
  SecureStorageManager._internal();

  static const accessTokenKey = 'access_token';

  // first_unlock_this_device: readable after first unlock (background push
  // registration), never in iCloud backups, never moved to a new device.
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
    mOptions: MacOsOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
    aOptions: AndroidOptions(),
  );

  String? _accessToken;
  Future<bool> _writes = Future.value(true);

  /// Current bearer token, or null when signed out.
  String? get accessToken => _accessToken;

  Future<void> init() async {
    await _writes;
    try {
      _accessToken = await _storage.read(key: accessTokenKey);
    } catch (error) {
      // An unreadable store (e.g. Keystore reset) means signed out.
      debugPrint('SecureStorageManager: read failed (${error.runtimeType})');
      _accessToken = null;
      await clear();
    }
  }

  /// Resolves false when the disk write failed (memory is still updated).
  Future<bool> saveAccessToken(String token) {
    _accessToken = token;
    return _enqueue(() => _storage.write(key: accessTokenKey, value: token));
  }

  /// Removes every secret, in memory and on disk.
  Future<bool> clear() {
    _accessToken = null;
    return _enqueue(_storage.deleteAll);
  }

  Future<bool> _enqueue(Future<void> Function() write) {
    final next = _writes.then((_) async {
      try {
        await write();
        return true;
      } catch (error) {
        debugPrint('SecureStorageManager: write failed (${error.runtimeType})');
        return false;
      }
    });
    _writes = next;
    return next;
  }
}
