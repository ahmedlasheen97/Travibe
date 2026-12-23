import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/models/public_user_model.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';

/// Answers `status` per user; a user in [gates] waits for its completer.
class StatusRepo extends FollowRepo {
  final checks = <String>[];
  final answers = <String, FollowStatus>{};
  final gates = <String, Completer<FollowStatus>>{};
  final mutations = <String, Completer<PublicUserModel>>{};

  @override
  Future<FollowStatus> status(String id) async {
    checks.add(id);
    final gate = gates[id];
    if (gate != null) return gate.future;
    return answers[id] ?? FollowStatus(userId: id, isFollowing: false);
  }

  @override
  Future<PublicUserModel> setFollowing(String id, bool following) =>
      (mutations[id] = Completer<PublicUserModel>()).future;
}

FollowStatus following(String id) =>
    FollowStatus(userId: id, isFollowing: true);
FollowStatus declined(String id) =>
    FollowStatus(userId: id, isFollowing: false);

void main() {
  late StatusRepo repo;
  late FollowCubit cubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('requested-recheck');
    repo = StatusRepo();
    cubit = FollowCubit(repo: repo);
  });
  tearDown(() async {
    await cubit.close();
    await PreferencesManager().clear();
  });

  /// rawan (7) is a private account I asked to follow.
  void requested(String id) =>
      cubit.seed(id, following: false, requested: true);

  FollowRelation relation(String id) => cubit.state.relationOf(id);

  test('requested, then the status check says following', () async {
    requested('7');
    expect(relation('7'), FollowRelation.requested);
    repo.answers['7'] = following('7');
    await cubit.recheckRequested(among: ['7']);
    expect(repo.checks, ['7']);
    expect(relation('7'), FollowRelation.following);
  });

  test('requested, then declined: Follow again', () async {
    requested('7');
    repo.answers['7'] = declined('7');
    await cubit.recheckRequested(among: ['7']);
    expect(relation('7'), FollowRelation.follow);
  });

  test('still pending stays requested', () async {
    requested('7');
    repo.answers['7'] = const FollowStatus(
      userId: '7',
      isFollowing: false,
      followRequested: true,
    );
    await cubit.recheckRequested(among: ['7']);
    expect(relation('7'), FollowRelation.requested);
  });

  test('no status check for authors not in "requested"', () async {
    cubit.seed('8', following: true);
    cubit.seed('9', following: false);
    requested('7');
    await cubit.recheckRequested(among: ['7', '8', '9', '10']);
    expect(repo.checks, ['7']);
    await cubit.recheckRequested(among: ['8', '9', '10']);
    expect(repo.checks, ['7'], reason: '7 is no longer requested');
  });

  test('once per author per refresh; none while one is in flight', () async {
    requested('7');
    requested('11');
    final gate = repo.gates['7'] = Completer<FollowStatus>();
    final first = cubit.recheckRequested(among: ['7', '7', '11']);
    final second = cubit.recheckRequested(among: ['7']);
    await second;
    expect(repo.checks, ['7', '11']);
    gate.complete(following('7'));
    await first;
    expect(relation('7'), FollowRelation.following);
  });

  test('only within [among]; null checks every pending request', () async {
    requested('7');
    requested('11');
    repo.answers['11'] = const FollowStatus(
      userId: '11',
      isFollowing: false,
      followRequested: true,
    );
    await cubit.recheckRequested(among: ['11']);
    expect(repo.checks, ['11']);
    repo.checks.clear();
    await cubit.recheckRequested();
    expect(repo.checks.toSet(), {'7', '11'});
  });

  test('my own follow action in flight wins over the check', () async {
    requested('7');
    // Cancel the request; the server hasn't answered yet.
    final cancel = cubit.toggle(
      '7',
      currentlyFollowing: false,
      currentlyRequested: true,
    );
    expect(relation('7'), FollowRelation.follow);
    await cubit.recheckRequested(among: ['7']);
    expect(repo.checks, isEmpty, reason: 'no longer requested');
    repo.mutations['7']!.complete(
      PublicUserModel.fromJson({'id': 7, 'is_following': false}),
    );
    await cancel;
    expect(relation('7'), FollowRelation.follow);
  });

  test('a check that started before my action never overwrites it', () async {
    requested('7');
    final gate = repo.gates['7'] = Completer<FollowStatus>();
    final check = cubit.recheckRequested(among: ['7']);
    // I cancel while the check is in flight; the check then says pending.
    final cancel = cubit.toggle(
      '7',
      currentlyFollowing: false,
      currentlyRequested: true,
    );
    repo.mutations['7']!.complete(
      PublicUserModel.fromJson({'id': 7, 'is_following': false}),
    );
    await cancel;
    gate.complete(
      const FollowStatus(
        userId: '7',
        isFollowing: false,
        followRequested: true,
      ),
    );
    await check;
    expect(relation('7'), FollowRelation.follow);
  });

  test('accepted notification: following at once, no request', () {
    requested('7');
    cubit.requestAccepted('7');
    expect(relation('7'), FollowRelation.following);
    expect(repo.checks, isEmpty);
  });

  test('accepted notification for someone not requested changes nothing', () {
    cubit.seed('8', following: false);
    cubit.requestAccepted('8');
    cubit.requestAccepted('9');
    expect(relation('8'), FollowRelation.follow);
    expect(cubit.state.knows('9'), isFalse);
  });

  test('a loaded profile replaces "requested"', () {
    requested('7');
    cubit.seed('7', following: true, requested: false);
    expect(relation('7'), FollowRelation.following);
    // Fill-only otherwise: a known "following" is kept.
    cubit.seed('7', following: false);
    expect(relation('7'), FollowRelation.following);
  });
}
