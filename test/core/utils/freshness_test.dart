import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/utils/freshness.dart';
import 'package:travibe/features/chats/cubit/chat_unread_cubit.dart';
import 'package:travibe/features/follow/cubit/follow_users_cubit.dart';
import 'package:travibe/features/notifications/cubit/notification_activity.dart';
import 'package:travibe/features/notifications/data/notification_model.dart';
import 'package:travibe/features/notifications/data/notifications_repo.dart';
import 'package:travibe/features/search/data/users_page_model.dart';
import 'package:travibe/features/stories/cubit/stories_cubit.dart';
import 'package:travibe/features/stories/data/stories_repo.dart';
import 'package:travibe/features/stories/data/story_model.dart';

import '../../features/chats/chat_fakes.dart';

class _Stories extends StoriesRepo {
  int calls = 0;
  @override
  Future<StoriesPage> getStories({int page = 1}) async {
    calls++;
    return StoriesPage.fromJson({
      'data': [],
      'meta': {'current_page': 1, 'last_page': 1, 'per_page': 15, 'total': 0},
      'links': {'next': null},
    });
  }
}

class _Counts extends NotificationsRepo {
  int calls = 0;
  @override
  Future<NotificationUnreadCount> unreadCount() async {
    calls++;
    return NotificationUnreadCount.fromJson({
      'data': {'unread_count': 2},
    });
  }
}

void main() {
  late DateTime now;
  DateTime clock() => now;
  final prefs = PreferencesManager();

  setUp(() async {
    now = DateTime(2026, 11, 30, 12);
    SharedPreferences.setMockInitialValues({});
    await prefs.init();
    await prefs.clearSession();
    await prefs.saveToken('token');
  });

  test('Freshness tracks age against a window', () {
    final fresh = Freshness(clock: clock);
    expect(fresh.isFresh(const Duration(minutes: 1)), isFalse);
    fresh.mark();
    now = now.add(const Duration(seconds: 59));
    expect(fresh.isFresh(const Duration(minutes: 1)), isTrue);
    now = now.add(const Duration(seconds: 1));
    expect(fresh.isFresh(const Duration(minutes: 1)), isFalse);
    fresh
      ..mark()
      ..reset();
    expect(fresh.isFresh(const Duration(minutes: 1)), isFalse);
  });

  test('stories: load and refreshIfStale reuse a recent page one', () async {
    final repo = _Stories();
    final cubit = StoriesCubit(repo: repo, session: prefs, now: clock);
    addTearDown(cubit.close);
    await cubit.load();
    expect(repo.calls, 1);

    now = now.add(const Duration(seconds: 10));
    await cubit.load(); // e.g. Home remounting seconds later.
    await cubit.refreshIfStale(const Duration(minutes: 2));
    expect(repo.calls, 1);

    now = now.add(const Duration(minutes: 3));
    await cubit.refreshIfStale(const Duration(minutes: 2));
    expect(repo.calls, 2);

    await cubit.refresh(); // Pull-to-refresh and publishing always fetch.
    expect(repo.calls, 3);
  });

  test('stories: an account switch refetches for the new account', () async {
    final repo = _Stories();
    final cubit = StoriesCubit(repo: repo, session: prefs, now: clock);
    addTearDown(cubit.close);
    await cubit.load();
    await prefs.saveToken('other');
    await Future<void>.delayed(Duration.zero); // The session refresh.
    final afterSwitch = repo.calls;
    await cubit.refreshIfStale(const Duration(minutes: 2));
    expect(afterSwitch, 2);
    expect(repo.calls, 2);
  });

  test('suggestions: refreshIfStale skips a recent list', () async {
    var calls = 0;
    final cubit = FollowUsersCubit(
      clock: clock,
      loadPage: (page) async {
        calls++;
        return UsersPageModel(
          users: const [],
          currentPage: 1,
          lastPage: 1,
          total: 0,
        );
      },
    );
    addTearDown(cubit.close);
    await cubit.load();
    now = now.add(const Duration(minutes: 5));
    await cubit.refreshIfStale(const Duration(minutes: 10));
    expect(calls, 1);
    now = now.add(const Duration(minutes: 6));
    await cubit.refreshIfStale(const Duration(minutes: 10));
    expect(calls, 2);
    await cubit.load(force: true); // Pull-to-refresh.
    expect(calls, 3);
  });

  test(
    'notification badge: quick re-checks are skipped, forced ones are not',
    () async {
      final repo = _Counts();
      final activity = NotificationActivity(repo: repo);
      addTearDown(activity.dispose);
      await activity.refreshIfStale(const Duration(seconds: 15));
      await activity.refreshIfStale(const Duration(seconds: 15));
      expect(repo.calls, 1);
      expect(activity.count, 2);
      await activity.refresh(); // Push hints and realtime events.
      expect(repo.calls, 2);
    },
  );

  test(
    'chat badge: quick re-checks are skipped, forced ones are not',
    () async {
      final repo = FakeChatRepository();
      final unread = ChatUnreadCubit(
        repository: repo,
        reconcileInterval: Duration.zero,
      );
      addTearDown(unread.close);
      final owner = Object();
      unread
        ..attach(owner)
        ..account('1');
      await unread.refresh();
      final scanned = repo.loads;
      expect(scanned, greaterThan(0));

      await unread.refreshIfStale(const Duration(seconds: 15));
      expect(repo.loads, scanned);

      await unread.refresh();
      expect(repo.loads, greaterThan(scanned));
    },
  );
}
