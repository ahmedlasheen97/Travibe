import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/models/public_user_model.dart';
import 'package:travibe/features/follow/data/follow_errors.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import 'package:travibe/l10n/l10n.dart';

/// What the follow button shows for a user.
enum FollowRelation { follow, following, requested }

class FollowState {
  FollowState({
    Map<String, bool> following = const {},
    Map<String, bool> followsYou = const {},
    Map<String, bool> requested = const {},
    Map<String, PublicUserModel> users = const {},
    Set<String> pending = const {},
    this.revision = 0,
  }) : following = Map.unmodifiable(following),
       followsYou = Map.unmodifiable(followsYou),
       requested = Map.unmodifiable(requested),
       users = Map.unmodifiable(users),
       pending = Set.unmodifiable(pending);
  final Map<String, bool> following;
  final Map<String, bool> followsYou;

  /// Pending outgoing follow requests (private accounts).
  final Map<String, bool> requested;
  final Map<String, PublicUserModel> users;
  final Set<String> pending;

  /// Advances only for confirmed mutations, allowing feed invalidation.
  final int revision;

  /// Whether this session has a confirmed, seeded or optimistic relation
  /// for [id] (as opposed to only a feed model's default).
  bool knows(String id) =>
      following.containsKey(id) || requested.containsKey(id);

  /// Users whose known relation is a pending request (temporary: they may
  /// have accepted or declined since).
  Iterable<String> get requestedIds => requested.entries
      .where((e) => e.value && following[e.key] != true)
      .map((e) => e.key);

  FollowRelation relationOf(
    String id, {
    bool initialFollowing = false,
    bool initialRequested = false,
  }) {
    if (following[id] ?? initialFollowing) return FollowRelation.following;
    if (requested[id] ?? initialRequested) return FollowRelation.requested;
    return FollowRelation.follow;
  }
}

/// When and for which session a server read (a feed page, a cached page)
/// was taken; see [FollowCubit.acceptReads].
typedef FollowRead = ({DateTime at, int session});

/// One server-read relation for [FollowCubit.acceptReads].
typedef FollowSnapshot = ({bool following, bool requested});

/// Scoped to Root, never a process-wide singleton or a persisted account cache.
class FollowCubit extends Cubit<FollowState> {
  FollowCubit({FollowRepo? repo, DateTime Function()? clock})
    : repo = repo ?? FollowRepo(),
      _clock = clock ?? DateTime.now,
      super(FollowState()) {
    _preferences.addListener(_sessionChanged);
  }
  final _preferences = PreferencesManager();
  final DateTime Function() _clock;
  int _generation = 0;

  /// When my latest follow action on a user started or settled. Reads taken
  /// at or before it are older than what I did, so they never apply.
  final Map<String, DateTime> _actionAt = {};

  /// When the newest applied server read for a user was taken; an older
  /// read (e.g. a cached page shown later) never overwrites it.
  final Map<String, DateTime> _observedAt = {};

  /// Users with a background status re-check in flight.
  final Set<String> _rechecking = {};

  /// Logout and account switch: nothing of the previous account survives.
  void _sessionChanged() {
    ++_generation;
    _rechecking.clear();
    _blocked.clear();
    _blockPending.clear();
    _actionAt.clear();
    _observedAt.clear();
    if (!isClosed) emit(FollowState());
  }

  /// Mark a network read taken now; pass it to [acceptReads] with its result.
  FollowRead startRead() =>
      (at: _clock(), session: _preferences.sessionRevision);

  /// Mark data saved at [savedAt] (e.g. a cached feed page).
  FollowRead cachedRead(DateTime savedAt) =>
      (at: savedAt, session: _preferences.sessionRevision);

  /// Applies server-read relations (e.g. post authors) so every card agrees.
  /// Callers pass only fields the server actually sent. Skipped for a user
  /// when the read is from another session, a follow action of mine is in
  /// progress, my last action settled at or after the read, or a newer read
  /// already applied. No revision bump: this is not a mutation.
  void acceptReads(Map<String, FollowSnapshot> relations, FollowRead read) {
    if (isClosed || read.session != _preferences.sessionRevision) return;
    final following = {...state.following};
    final requested = {...state.requested};
    var changed = false;
    for (final MapEntry(key: id, value: relation) in relations.entries) {
      if (state.pending.contains(id)) continue;
      final action = _actionAt[id];
      if (action != null && !read.at.isAfter(action)) continue;
      final seen = _observedAt[id];
      if (seen != null && read.at.isBefore(seen)) continue;
      _observedAt[id] = read.at;
      final isRequested = !relation.following && relation.requested;
      if (following[id] == relation.following && requested[id] == isRequested) {
        continue;
      }
      following[id] = relation.following;
      requested[id] = isRequested;
      changed = true;
    }
    if (!changed) return;
    emit(
      FollowState(
        following: following,
        followsYou: state.followsYou,
        requested: requested,
        users: state.users,
        pending: state.pending,
        revision: state.revision,
      ),
    );
  }

  /// Refresh, resume or a notification: re-reads the real status of every
  /// user in [among] (all when null) whose known relation is "requested",
  /// once each, skipping users already being checked or with a follow action
  /// of mine in progress. Answers go through [acceptReads], so my own later
  /// action still wins. Other users are never checked.
  Future<void> recheckRequested({Iterable<String>? among}) async {
    if (isClosed || !_preferences.hasSession) return;
    final scope = among?.toSet();
    final ids = {
      for (final id in state.requestedIds)
        if ((scope == null || scope.contains(id)) &&
            !state.pending.contains(id) &&
            !_blockPending.contains(id) &&
            !_rechecking.contains(id))
          id,
    };
    if (ids.isEmpty) return;
    _rechecking.addAll(ids);
    final generation = _generation;
    await Future.wait([
      for (final id in ids)
        () async {
          final read = startRead();
          try {
            final result = await repo.status(id);
            if (!_current(generation)) return;
            acceptReads({
              id: (
                following: result.isFollowing,
                requested: !result.isFollowing && result.followRequested,
              ),
            }, read);
          } catch (_) {
            // Keep "requested"; the next refresh checks again.
          } finally {
            if (_current(generation)) _rechecking.remove(id);
          }
        }(),
    ]);
  }

  /// A new "follow request accepted" notification from [id]: following now.
  /// Applies only while I am known to be waiting on that request and have no
  /// follow action on them in progress. Stamped with this device's clock (as
  /// my actions are), not the server's `created_at`, so clock skew can't
  /// drop it.
  void requestAccepted(String id) {
    if (isClosed || !state.requestedIds.contains(id)) return;
    acceptReads({id: (following: true, requested: false)}, startRead());
  }

  bool _current(int generation) => !isClosed && generation == _generation;
  @override
  Future<void> close() {
    ++_generation;
    _preferences.removeListener(_sessionChanged);
    return super.close();
  }

  final FollowRepo repo;

  final Set<String> _blocked = {};
  final Set<String> _blockPending = {};

  bool canInteract(String id) =>
      !_blocked.contains(id) && !_blockPending.contains(id);

  void setBlockPending(String id, bool pending) {
    if (isClosed) return;
    if (pending) {
      _blockPending.add(id);
    } else {
      _blockPending.remove(id);
    }
    _update(pending: {...state.pending});
  }

  /// Block responses preserve follows; never synthesize an unfollow.
  void applyBlockStatus(String id, bool blocked, {PublicUserModel? user}) {
    if (isClosed) return;
    if (blocked) {
      _blocked.add(id);
    } else {
      _blocked.remove(id);
    }
    _update(
      userId: user?.id,
      following: user?.isFollowing,
      user: user,
      pending: {...state.pending},
    );
  }

  /// Records server-read relationship flags (e.g. a loaded profile) so every
  /// card for this user agrees. Fills only unknown values: confirmed
  /// mutations and status checks are never overridden, and no revision bump.
  /// A known "requested" is temporary, so a read relation replaces it (unless
  /// my own follow action came later, see [acceptReads]).
  void seed(String id, {bool? following, bool? followsYou, bool? requested}) {
    if (isClosed || state.pending.contains(id)) return;
    if (following != null && state.requestedIds.contains(id)) {
      acceptReads({
        id: (following: following, requested: requested ?? false),
      }, startRead());
    }
    final addFollowing = following != null && state.following[id] == null;
    final addFollowsYou = followsYou != null && state.followsYou[id] == null;
    final addRequested = requested != null && state.requested[id] == null;
    if (!addFollowing && !addFollowsYou && !addRequested) return;
    _update(
      userId: id,
      following: addFollowing ? following : null,
      followsYou: addFollowsYou ? followsYou : null,
      requested: addRequested ? requested : null,
      pending: {...state.pending},
    );
  }

  /// A follow request from [id] was accepted: they now follow me.
  void markFollowsYou(String id, {PublicUserModel? user}) {
    if (isClosed) return;
    _update(
      userId: id,
      followsYou: true,
      user: user,
      pending: {...state.pending},
      mutated: true,
    );
  }

  void _update({
    String? userId,
    bool? following,
    PublicUserModel? user,
    required Set<String> pending,
    bool mutated = false,
    bool? followsYou,
    bool? requested,
  }) {
    final users = {...state.users};
    if (user != null) users[user.id] = user;
    emit(
      FollowState(
        following: {
          ...state.following,
          if (userId != null && following != null) userId: following,
        },
        followsYou: {
          ...state.followsYou,
          if (userId != null && followsYou != null) userId: followsYou,
        },
        requested: {
          ...state.requested,
          if (userId != null && requested != null) userId: requested,
        },
        users: users,
        pending: pending,
        revision: state.revision + (mutated ? 1 : 0),
      ),
    );
  }

  /// Sets (or, when null, forgets) [id]'s following/requested flags without
  /// touching anything else: used for optimistic updates and their rollback.
  void _setRelation(
    String id, {
    required bool? following,
    required bool? requested,
    required Set<String> pending,
  }) {
    Map<String, bool> put(Map<String, bool> map, bool? value) => {...map}
      ..remove(id)
      ..addAll({id: ?value});
    emit(
      FollowState(
        following: put(state.following, following),
        followsYou: state.followsYou,
        requested: put(state.requested, requested),
        users: state.users,
        pending: pending,
        revision: state.revision,
      ),
    );
  }

  /// Follows, or — when following or requested — unfollows / cancels the
  /// pending request. Private accounts answer a follow with a request.
  ///
  /// Optimistic: every card for [id] shows the new relation at once (a
  /// request when [isPrivate]); a failure restores the previous one.
  Future<ApiError?> toggle(
    String id, {
    required bool currentlyFollowing,
    bool currentlyRequested = false,
    bool isPrivate = false,
  }) async {
    if (isClosed || state.pending.contains(id)) return null;
    if (!canInteract(id)) {
      return ApiError(
        message: L10n.current.unblockUserBeforeChangingFollowStatus,
      );
    }
    final generation = _generation;
    final relation = state.relationOf(
      id,
      initialFollowing: currentlyFollowing,
      initialRequested: currentlyRequested,
    );
    final next = relation == FollowRelation.follow;
    final previousFollowing = state.following[id];
    final previousRequested = state.requested[id];
    _actionAt[id] = _clock();
    _setRelation(
      id,
      following: next && !isPrivate,
      requested: next && isPrivate,
      pending: {...state.pending, id},
    );
    try {
      final user = await repo.setFollowing(id, next);
      if (!_current(generation)) return null;
      if (user.id != id) {
        throw ApiError(message: L10n.current.followReturnedDifferentUser);
      }
      _actionAt[id] = _clock();
      _update(
        userId: id,
        following: user.isFollowing,
        requested: !user.isFollowing && user.followRequested,
        user: user,
        pending: {...state.pending}..remove(id),
        mutated: true,
      );
      return null;
    } catch (e) {
      if (!_current(generation)) return null;
      final error = followError(e, following: next);
      _actionAt[id] = _clock();
      _setRelation(
        id,
        following: previousFollowing,
        requested: previousRequested,
        pending: {...state.pending},
      );
      // A conflict indicates that local state may be stale; reconcile without
      // replaying the mutation or treating the conflict as a successful action.
      if (error.statusCode == 409 && _current(generation)) {
        try {
          final result = await repo.status(id);
          if (_current(generation)) {
            _update(
              userId: id,
              following: result.isFollowing,
              requested: !result.isFollowing && result.followRequested,
              pending: {...state.pending},
            );
          }
        } catch (_) {
          // Keep the original backend conflict available to the caller.
        }
      }
      if (_current(generation)) {
        _update(pending: {...state.pending}..remove(id));
      }
      return error;
    }
  }

  Future<ApiError?> checkStatus(String id) async {
    if (isClosed || state.pending.contains(id) || _blockPending.contains(id)) {
      return null;
    }
    final generation = _generation;
    _update(pending: {...state.pending, id});
    try {
      final result = await repo.status(id);
      if (_current(generation)) {
        _observedAt[id] = _clock();
        _update(
          userId: id,
          following: result.isFollowing,
          requested: !result.isFollowing && result.followRequested,
          pending: {...state.pending}..remove(id),
        );
      }
      return null;
    } catch (e) {
      if (_current(generation)) {
        _update(pending: {...state.pending}..remove(id));
      }
      return _error(e);
    }
  }

  Future<ApiError?> removeFollower(String id) async {
    if (isClosed || state.pending.contains(id)) return null;
    if (!canInteract(id)) {
      return ApiError(message: L10n.current.userUnavailable);
    }
    final generation = _generation;
    _update(pending: {...state.pending, id});
    try {
      await repo.removeFollower(id);
      if (!_current(generation)) return null;
      _update(
        userId: id,
        followsYou: false,
        user: state.users[id]?.copyWith(followsYou: false),
        pending: {...state.pending}..remove(id),
        mutated: true,
      );
      return null;
    } catch (error) {
      if (!_current(generation)) return null;
      _update(pending: {...state.pending}..remove(id));
      return _error(error);
    }
  }

  ApiError _error(Object e) => followError(e);
}
