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
  // Writes chain only while one is in flight. An idle manager starts the
  // next write directly, so no long-lived future is shared across zones
  // (a stale one deadlocks `testWidgets`' fake-async zone).
  Future<bool> _tail = Future.value(true);
  int _pending = 0;

  /// Current bearer token, or null when signed out.
  String? get accessToken => _accessToken;

  Future<void> init() async {
    if (_pending > 0) await _tail;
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

  /// Pending reel uploads: their signed links let anyone upload.
  static const reelJobsKey = 'reel_jobs';

  Future<String?> readReelJobs() async {
    if (_pending > 0) await _tail;
    try {
      return await _storage.read(key: reelJobsKey);
    } catch (error) {
      debugPrint('SecureStorageManager: read failed (${error.runtimeType})');
      return null;
    }
  }

  /// Null removes them. Runs in order with [clear], so nothing written before
  /// a sign-out can survive it.
  Future<bool> saveReelJobs(String? value) => _enqueue(
    () => value == null
        ? _storage.delete(key: reelJobsKey)
        : _storage.write(key: reelJobsKey, value: value),
  );

  /// Removes every secret, in memory and on disk.
  Future<bool> clear() {
    _accessToken = null;
    return _enqueue(_storage.deleteAll);
  }

  Future<bool> _enqueue(Future<void> Function() write) {
    final next = _pending++ == 0 ? _run(write) : _tail.then((_) => _run(write));
    _tail = next;
    return next;
  }

  Future<bool> _run(Future<void> Function() write) async {
    try {
      await write();
      return true;
    } catch (error) {
      debugPrint('SecureStorageManager: write failed (${error.runtimeType})');
      return false;
    } finally {
      _pending--;
    }
  }
}
