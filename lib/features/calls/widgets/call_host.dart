import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/notifications/notification_soft_ask.dart';
import 'package:travibe/core/notifications/push_notifications_host.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/chats/data/chat_reverb_service.dart';
import 'package:travibe/features/chats/widgets/chat_reverb_host.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import '../cubit/call_cubit.dart';
import '../data/call_models.dart';
import '../data/call_notifications.dart';
import '../screens/call_screen.dart';
import 'call_microphone.dart';

/// Owns the app's one call: feeds it account, socket, push and lifecycle
/// events, and opens its screen above everything once Root is on screen.
class CallHost extends StatefulWidget {
  const CallHost({
    super.key,
    required this.navigatorKey,
    required this.child,
    this.cubit,
    this.microphone,
    this.askNotifications,
  });
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;
  final CallCubit? cubit;

  /// Defaults to [ensureCallMicrophone].
  final CallMicrophoneCheck? microphone;

  /// Runs before a call this user starts; defaults to the notifications soft
  /// ask. Whatever the answer, the call goes on.
  final Future<void> Function(BuildContext context)? askNotifications;

  @override
  State<CallHost> createState() => CallHostState();
}

class CallHostState extends State<CallHost> with WidgetsBindingObserver {
  late final CallCubit _cubit = widget.cubit ?? CallCubit();
  late final _user = context.read<CurrentUserCubit>();
  StreamSubscription<CurrentUserState>? _account;
  StreamSubscription<CallState>? _states;
  StreamSubscription<BlockState>? _blocks;
  StreamSubscription<String>? _pushes;
  final _reverbEvents = <StreamSubscription<dynamic>>[];
  ChatReverbService? _reverb;
  Object? _push, _root;
  Route<void>? _route;
  String? _acceptWhenReady;
  bool _started = false, _openWhenReady = false;

  /// The banner shows while a call is live and its screen is not.
  final bannerVisible = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _states = _cubit.stream.listen(_changed);
    _account = _user.stream.listen(_accountChanged);
    _accountChanged(_user.state);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reverb = ChatReverbScope.maybeOf(context);
    if (!identical(reverb, _reverb)) {
      _dropReverb();
      _reverb = reverb;
      if (reverb != null) {
        _cubit.socketUp = () => reverb.connected;
        _reverbEvents.addAll([
          reverb.calls.listen(_cubit.onServerCall),
          reverb.signals.listen((signal) {
            // Whatever was missed while the socket was away.
            if (signal.name == 'reconcile') unawaited(_cubit.sync());
          }),
        ]);
      }
    }
    final push = PushNotificationsScope.maybeOf(context)?.service;
    if (!identical(push, _push)) {
      _push = push;
      unawaited(_pushes?.cancel() ?? Future.value());
      _pushes = push?.calls.listen((id) => unawaited(_cubit.incomingHint(id)));
    }
  }

  void _dropReverb() {
    for (final event in _reverbEvents) {
      unawaited(event.cancel());
    }
    _reverbEvents.clear();
  }

  void _accountChanged(CurrentUserState state) {
    if (!identical(state, _user.state)) return;
    final id = state.profile?.emailVerifiedAt?.isNotEmpty == true
        ? state.profile?.id
        : null;
    if (id != null && !PreferencesManager().hasSession) return;
    _cubit.account(id);
    if (id == null || _started) return;
    _started = true;
    unawaited(
      _cubit.notifications.start(
        _tapped,
        onOpen: _openOngoing,
        onHangUp: () => unawaited(_cubit.hangUp()),
      ),
    );
  }

  void _tapped(CallNotificationTap tap) {
    if (tap.accept) _acceptWhenReady = tap.callId;
    // Already here, with its screen minimized.
    if (_cubit.state case CallLive(:final callId) when callId == tap.callId) {
      _openOngoing();
    }
    unawaited(_cubit.incomingHint(tap.callId));
    _acceptIfReady();
  }

  /// The ongoing-call notification was tapped: straight to the call screen,
  /// or as soon as the call and Root are both there.
  void _openOngoing() {
    _openWhenReady = true;
    _openIfReady();
  }

  void _openIfReady() {
    if (!_openWhenReady || _root == null || _cubit.state is! CallLive) return;
    _openWhenReady = false;
    unawaited(resume());
  }

  /// "Accept" on the notification, once the call and Root are both there.
  void _acceptIfReady() {
    final state = _cubit.state;
    if (_acceptWhenReady == null ||
        _root == null ||
        state is! CallLive ||
        state.phase != CallPhase.incoming ||
        state.callId != _acceptWhenReady) {
      return;
    }
    _acceptWhenReady = null;
    unawaited(accept());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(_cubit.sync());
    unawaited(_ringingNotifications());
  }

  /// The app was opened from its icon while a call notification rings.
  Future<void> _ringingNotifications() async {
    for (final id in await _cubit.notifications.ringing()) {
      if (mounted) await _cubit.incomingHint(id);
    }
  }

  // Root -------------------------------------------------------------------

  /// Root is on screen: calls may open above it. Blocking the other person
  /// ends the call.
  void attach(Object owner, BlockCubit blocks) {
    _root = owner;
    unawaited(_blocks?.cancel() ?? Future.value());
    _blocks = blocks.stream.listen(
      (state) => _cubit.blockedUsers({...state.blockedIds, ...state.pending}),
    );
    _changed(_cubit.state);
    unawaited(_ringingNotifications());
  }

  void detach(Object owner) {
    if (!identical(_root, owner)) return;
    _root = null;
    unawaited(_blocks?.cancel() ?? Future.value());
    _blocks = null;
    // Root is being disposed: no rebuild of the banner in this frame.
    scheduleMicrotask(_syncBanner);
  }

  void _changed(CallState state) {
    if (!mounted) return;
    _reverb?.holdForCall(
      state is CallLive && state.phase != CallPhase.rejoinable,
    );
    switch (state) {
      case CallIdle():
        _closeScreen();
      case CallLive(phase: CallPhase.starting || CallPhase.incoming):
        if (_lastShown != (state.callId ?? state.since)) {
          _lastShown = state.callId ?? state.since;
          if (_root != null) {
            open();
          } else {
            _lastShown = null;
          }
        }
      case CallLive():
        break;
      case CallEnded():
        // Minimized: the chat message and the banner's end say enough.
        if (_route == null) _cubit.dismiss();
    }
    _syncBanner();
    _openIfReady();
    _acceptIfReady();
  }

  /// The call whose screen already opened by itself; minimizing it keeps it
  /// minimized.
  Object? _lastShown;

  void _syncBanner() {
    if (!mounted) return;
    bannerVisible.value =
        _root != null && _route == null && _cubit.state is CallLive;
  }

  // Screen -----------------------------------------------------------------

  /// Opens the call screen (banner, chat card or a new call).
  void open() {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null || _route != null || _cubit.state is CallIdle) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final route = _route = MaterialPageRoute<void>(
      fullscreenDialog: true,
      settings: const RouteSettings(name: 'voice-call'),
      builder: (_) => BlocProvider<CallCubit>.value(
        value: _cubit,
        child: CallScreen(
          onAccept: () => unawaited(accept()),
          onRated: _cubit.rate,
        ),
      ),
    );
    _syncBanner();
    unawaited(
      navigator.push(route).whenComplete(() {
        if (!identical(_route, route)) return;
        _route = null;
        if (_cubit.state is CallEnded) _cubit.dismiss();
        _syncBanner();
      }),
    );
  }

  void _closeScreen() {
    final route = _route;
    _route = null;
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      route.navigator?.pop();
    } else {
      route.navigator?.removeRoute(route);
    }
  }

  Future<bool> _microphone() async {
    final context = widget.navigatorKey.currentContext;
    return context != null &&
        context.mounted &&
        await (widget.microphone ?? ensureCallMicrophone)(context);
  }

  Future<void> _askNotifications() async {
    final context = widget.navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    try {
      await (widget.askNotifications?.call(context) ??
          NotificationSoftAsk.maybeShow(
            context,
            NotificationPromptTrigger.firstCall,
          ));
    } catch (_) {
      // Never in the way of the call.
    }
  }

  Future<void> accept() async {
    if (await _microphone()) await _cubit.accept();
  }

  /// Banner tap; a call from before a restart is rejoined first.
  Future<void> resume() async {
    final state = _cubit.state;
    if (state is CallLive && state.phase == CallPhase.rejoinable) {
      if (!await _microphone()) return;
      unawaited(_cubit.rejoin());
    }
    if (mounted) open();
  }

  /// The chat's call button.
  Future<void> start(CallPerson peer, String conversationId) async {
    if (_cubit.live || !await _microphone()) return;
    await _askNotifications();
    await _cubit.start(peer, conversationId);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dropReverb();
    for (final sub in [_account, _states, _blocks, _pushes]) {
      unawaited(sub?.cancel() ?? Future.value());
    }
    bannerVisible.dispose();
    if (widget.cubit == null) unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider<CallCubit>.value(
    value: _cubit,
    child: CallScope(host: this, child: widget.child),
  );
}

class CallScope extends InheritedWidget {
  const CallScope({super.key, required this.host, required super.child});
  final CallHostState host;
  static CallHostState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CallScope>()?.host;
  @override
  bool updateShouldNotify(CallScope oldWidget) =>
      !identical(oldWidget.host, host);
}
