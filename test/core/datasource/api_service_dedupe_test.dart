import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/core/datasource/remotedata/dio_client.dart';

/// Counts real HTTP fetches; each waits for [gate] when set.
class _Adapter implements HttpClientAdapter {
  final paths = <String>[];
  Completer<void>? gate;
  int status = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.toString());
    await gate?.future;
    return ResponseBody.fromString(
      jsonEncode({'n': paths.length}),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Adapter adapter;
  late PreferencesManager prefs;

  ApiService service() {
    final client = DioClient();
    client.dio.httpClientAdapter = adapter;
    return ApiService(client: client);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = PreferencesManager();
    await prefs.init();
    await prefs.clearSession();
    await prefs.saveToken('token-a');
    adapter = _Adapter();
  });

  test(
    'concurrent identical GETs from different repos share one call',
    () async {
      adapter.gate = Completer<void>();
      final a = service().get('stories', queryParameters: {'page': 1});
      final b = service().get('stories', queryParameters: {'page': 1});
      final other = service().get('stories', queryParameters: {'page': 2});
      adapter.gate!.complete();
      final results = await Future.wait([a, b, other]);
      expect(adapter.paths, hasLength(2));
      expect(results[0], same(results[1]));
    },
  );

  test('sequential GETs are not cached', () async {
    await service().get('stories');
    await service().get('stories');
    expect(adapter.paths, hasLength(2));
  });

  test('requests from different sessions are never shared', () async {
    adapter.gate = Completer<void>();
    final a = service().get('feed/explore');
    await prefs.saveToken('token-b');
    final b = service().get('feed/explore');
    adapter.gate!.complete();
    await Future.wait([a, b]);
    expect(adapter.paths, hasLength(2));
  });

  test('getRecent reuses a fresh `user` response, get never does', () async {
    final first = await service().get('user');
    final reused = await service().getRecent(
      'user',
      maxAge: const Duration(seconds: 15),
    );
    expect(reused, same(first));
    expect(adapter.paths, hasLength(1));

    await service().get('user');
    expect(adapter.paths, hasLength(2));

    await service().getRecent('user', maxAge: Duration.zero);
    expect(adapter.paths, hasLength(3));
  });

  test('getRecent does not reuse another session\'s response', () async {
    await service().get('user');
    await prefs.saveToken('token-b');
    await service().getRecent('user', maxAge: const Duration(minutes: 1));
    expect(adapter.paths, hasLength(2));
  });

  test('failures are shared while in flight but never reused', () async {
    adapter
      ..status = 500
      ..gate = Completer<void>();
    final a = service().get('user');
    final b = service().get('user');
    adapter.gate!.complete();
    await expectLater(a, throwsA(isA<ApiError>()));
    await expectLater(b, throwsA(isA<ApiError>()));
    expect(adapter.paths, hasLength(1));

    adapter
      ..status = 200
      ..gate = null;
    await service().getRecent('user', maxAge: const Duration(minutes: 1));
    expect(adapter.paths, hasLength(2));
  });
}
