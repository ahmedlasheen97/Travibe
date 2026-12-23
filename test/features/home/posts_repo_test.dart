import '../../helpers/cursor_fixtures.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/features/home/data/posts_repo.dart';

class FakeApiService extends ApiService {
  String? endpoint;
  Map<String, dynamic>? query;
  Object? error;
  dynamic response = {
    'data': [
      {'id': 7, 'content': 'Hello'},
    ],
    'links': {'first': null, 'last': null, 'prev': null, 'next': null},
    'meta': cursorEnvelope(next: 'older|opaque==')['meta'],
  };

  @override
  Future<dynamic> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
  }) async {
    this.endpoint = endpoint;
    query = queryParameters;
    if (error != null) throw error!;
    return response;
  }
}

void main() {
  for (final feed in FeedType.values) {
    test(
      '${feed.name} uses documented path and pagination and parses posts',
      () async {
        final api = FakeApiService();
        final repo = PostsRepo(apiService: api);
        final result = await repo.getPosts(
          feed: feed,
          cursor: 'next/+opaque==',
          perPage: 20,
        );
        expect(api.endpoint, 'feed/${feed.name}');
        expect(api.query, {'cursor': 'next/+opaque==', 'per_page': 20});
        expect(result.posts.single.id, '7');
        expect(result.pagination!.nextCursor, 'older|opaque==');
        expect(result.hasMore, isTrue);
      },
    );
  }

  test('preserves ApiError identity including status', () async {
    final api = FakeApiService();
    final error = ApiError(message: 'Unauthenticated', statusCode: 401);
    api.error = error;
    expect(PostsRepo(apiService: api).getPosts(), throwsA(same(error)));
  });

  test('malformed response is an error rather than an empty feed', () async {
    final api = FakeApiService()..response = {'data': null};
    expect(PostsRepo(apiService: api).getPosts(), throwsA(isA<ApiError>()));
  });

  test('rejects unsupported pagination before sending a request', () async {
    final api = FakeApiService();
    final repo = PostsRepo(apiService: api);
    for (final size in [0, 101]) {
      await expectLater(repo.getPosts(perPage: size), throwsArgumentError);
    }
    await expectLater(repo.getPosts(cursor: ''), throwsArgumentError);
    expect(api.endpoint, isNull);
  });

  test('[post-author] logs only the author id and follow flags', () async {
    SharedPreferences.setMockInitialValues({});
    final lines = <String>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    addTearDown(() => debugPrint = original);
    final api = FakeApiService()
      ..response = {
        'data': [
          {
            'id': 7,
            'user_id': 5,
            'user': {
              'id': 5,
              'name': 'Sami Private',
              'username': 'sami',
              'email': 'sami@example.com',
              'phone': '+201000000000',
              'avatar_url': 'https://media.invalid/a.jpg',
              'is_following': false,
            },
          },
          // Same author again: no second line.
          {
            'id': 8,
            'user_id': 5,
            'user': {'id': 5, 'name': 'Sami Private'},
          },
          // rawan: private, no flags from the server.
          {
            'id': 9,
            'user_id': 6,
            'user': {'id': 6, 'name': 'Rawan', 'is_private': true},
          },
        ],
        'links': {'first': null, 'last': null, 'prev': null, 'next': null},
        'meta': cursorEnvelope()['meta'],
      };
    final repo = PostsRepo(apiService: api);
    await repo.getPosts();
    api.response = {
      ...api.response as Map<String, dynamic>,
      'data': [(api.response as Map)['data'][0]],
    };
    await repo.listPosts(userId: 5);
    final logs = lines.where((l) => l.startsWith('[post-author]')).toList();
    expect(logs, [
      '[post-author] GET /feed/explore user_id=5 is_following=false '
          'follow_status=missing follow_requested=missing',
      '[post-author] GET /feed/explore user_id=6 is_following=missing '
          'follow_status=missing follow_requested=missing',
      '[post-author] GET /posts?user_id= user_id=5 is_following=false '
          'follow_status=missing follow_requested=missing',
    ]);
    for (final secret in [
      'Sami',
      'sami',
      'Rawan',
      'example.com',
      '+2010',
      'media.',
    ]) {
      expect(logs.join('\n'), isNot(contains(secret)));
    }
  });
}
