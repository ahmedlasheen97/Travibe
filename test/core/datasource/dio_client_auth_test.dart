import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/localdata/secure_storage_manager.dart';
import 'package:travibe/core/datasource/remotedata/dio_client.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final headers = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    headers.add(Map.of(options.headers));
    return ResponseBody.fromString(
      jsonEncode({}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;
  late DioClient client;

  setUp(() {
    adapter = _RecordingAdapter();
    client = DioClient()..dio.httpClientAdapter = adapter;
  });

  test('a token stored in secure storage is sent as the bearer', () async {
    SharedPreferences.setMockInitialValues({
      PreferencesManager.firstRunKey: true,
    });
    FlutterSecureStorage.setMockInitialValues({
      SecureStorageManager.accessTokenKey: 'keychain-token',
    });
    await PreferencesManager().init();
    await client.dio.get('me');
    expect(adapter.headers.single['Authorization'], 'Bearer keychain-token');
  });

  test('a migrated legacy token is sent as the bearer', () async {
    SharedPreferences.setMockInitialValues({'_token': 'legacy-token'});
    await PreferencesManager().init();
    await client.dio.get('me');
    expect(adapter.headers.single['Authorization'], 'Bearer legacy-token');
  });

  test('after logout no Authorization header is sent', () async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('live');
    await PreferencesManager().clearSession();
    await client.dio.get('me');
    expect(adapter.headers.single.containsKey('Authorization'), false);
  });
}
