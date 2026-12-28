import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/core/notifications/notification_soft_ask.dart';
import 'package:travibe/core/permissions/permission_flow.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/features/calls/cubit/call_cubit.dart';
import 'package:travibe/features/calls/widgets/call_chat_widgets.dart';
import '../data/chat_history_cache.dart';
import '../widgets/chat_request_controls.dart';
import '../widgets/chat_loading.dart';
import '../widgets/chat_network_banner.dart';
import '../widgets/chat_options.dart';
import 'conversation_details_screen.dart';
import 'chat_navigation.dart';
import 'package:flutter/services.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import '../widgets/chat_pending_media_bubble.dart';
import '../data/chat_media_selection.dart';
import '../widgets/chat_selected_media_tray.dart';
import '../data/chat_presence_presentation.dart';
import '../widgets/chat_pull_to_refresh.dart';
import '../widgets/chat_reverb_host.dart';
import '../data/chat_reverb_service.dart';
import '../data/chat_broadcast_event.dart';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:travibe/core/media/media_upload_service.dart';
import '../cubit/chat_audio_controller.dart';
import '../widgets/chat_composer.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/options_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/notifications/push_notifications_host.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/core/widgets/error_retry_view.dart';
import 'package:travibe/features/home/widgets/home_user_avatar.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import '../cubit/chat_cubit.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import '../widgets/chat_widgets.dart';
import '../data/chat_hidden_messages.dart';
import '../data/chat_message_reports.dart';
import '../widgets/chat_message_options_sheet.dart';
import '../widgets/chat_swipe_to_reply.dart';
import '../widgets/message_report_flow.dart';
import 'dart:math' as math;
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/stories/screens/open_shared_story.dart';
import 'package:travibe/core/widgets/user_profile_link.dart';
import 'package:travibe/l10n/l10n.dart';

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({
    super.key,
    required this.conversation,
    this.repository,
    this.currentUserId,
    this.mediaUploader,
    this.pickAttachments,
    this.receivedRequest = false,
    this.onRequestResolved,
    this.onDeleted,
    this.markReadOnOpen = true,
    this.loadStory,
    this.now,
    this.hiddenMessages,
    this.messageReports,
  });
  final ChatConversation conversation;

  /// "Delete for me" store; defaults to [ChatHiddenMessages.instance].
  final ChatHiddenMessages? hiddenMessages;

  /// Message reports; defaults to a real [ChatMessageReports].
  final ChatMessageReports? messageReports;

  /// Loads a story-reply's story before opening it; defaults to
  /// `StoriesRepo.getStory`.
  final SharedStoryLoader? loadStory;

  /// Clock for story-reply expiry; defaults to [DateTime.now].
  final DateTime Function()? now;

  /// False when the caller already marked this conversation read.
  final bool markReadOnOpen;
  final VoidCallback? onDeleted;
  final bool receivedRequest;
  final void Function(ChatConversation conversation, bool accepted)?
  onRequestResolved;
  final ChatRepository? repository;
  final String? currentUserId;
  final MediaUploadService? mediaUploader;
  final Future<List<XFile>> Function(ImageSource source)? pickAttachments;
  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen>
    with WidgetsBindingObserver {
  late final _repo = widget.repository ?? LaravelChatRepository();
  // Closing the history list cancels `_repo`; a read must survive leaving.
  late final ChatRepository _readRepo =
      widget.repository ?? LaravelChatRepository();
  bool _openReadStarted = false;
  Object get _historyKey =>
      (widget.repository ?? LaravelChatRepository, widget.conversation.id);
  late final _list = ChatListCubit<ChatMessage>(
    cacheKey: _historyKey,
    prependPages: true,
    mergeRefresh: true,
    reconcile: reconcileChatMessage,
    compare: (a, b) =>
        (int.tryParse(a.id) ?? 0).compareTo(int.tryParse(b.id) ?? 0),
    fetch: (next) => _repo.messages(widget.conversation.id, continuation: next),
    idOf: (message) => message.id,
    cancel: _repo.cancel,
  );
  late final _composer = ChatComposerCubit(
    cacheKey: (_historyKey, 'outbox'),
    repository: _repo,
    conversation: widget.receivedRequest
        ? widget.conversation.withSending(false)
        : widget.conversation,
    onSent: (message) => unawaited(_receivedSentMessage(message)),
    onEdited: _applyEdited,
    // Not `_repo`: leaving the chat must not cancel an edit being saved.
    editRepository: switch (_readRepo) {
      final ChatEditRepository repo => repo,
      _ => null,
    },
  );
  final _text = TextEditingController();
  final _textFocus = FocusNode();
  final _attachmentAnchor = GlobalKey();
  late final _scroll = ScrollController(
    initialScrollOffset:
        ChatHistoryCache.instance.read<double>((_historyKey, 'scroll')) ?? 0,
  );
  final _preferences = PreferencesManager();
  late final _audio = ChatAudioController();
  MediaUploadService? _uploader;
  CancelToken _uploadCancel = CancelToken();

  /// Set when the user taps X on the pending bubble's upload ring.
  bool _uploadCancelled = false;
  ChatMediaSelection? _pendingMedia;
  final _selections = ChatMediaSelectionQueue();
  bool _sendingSelections = false;
  double? _uploadProgress;
  bool _uploading = false, _picking = false, _managing = false;
  bool _allowPop = false;
  String? _mediaError;

  /// Failure text on the pending media bubble (its retry is the only one);
  /// null there means the default "Failed to send. Tap to retry.".
  String? _pendingError;
  static String get _uncertainLabel => L10n.current.deliveryUnknownTapCheck;
  String? _expandedMessageId;
  late final _hidden = widget.hiddenMessages ?? ChatHiddenMessages.instance;
  late final _reports = widget.messageReports ?? ChatMessageReports();

  /// Bubble keys for jumping to a quoted message.
  final _messageKeys = <String, GlobalKey>{};
  GlobalKey _messageKey(String id) =>
      _messageKeys.putIfAbsent(id, () => GlobalKey(debugLabel: 'msg-$id'));
  String? _highlightId;
  Timer? _highlightTimer;
  bool _jumping = false;
  void _hiddenChanged() {
    if (mounted) setState(() {});
  }

  Timer? _typingCooldown, _typingIdle;
  bool _retryBusy = false;
  bool _requestBusy = false, _accepting = false, _requestDialogOpen = false;
  bool _requestResolved = false;
  String? _requestError;
  bool get _pendingRequest {
    final value = _details ?? widget.conversation;
    return value.isAccepted != true &&
        (widget.receivedRequest ||
            (value.isAccepted == false && !widget.conversation.canSend));
  }

  bool get _blockedLocally {
    final id = (_details ?? widget.conversation).participant.id;
    final state = context.read<BlockCubit?>()?.state;
    return state?.isBlocked(id) == true || state?.pending.contains(id) == true;
  }

  bool? _lastLocalBlock;
  bool get _canSend =>
      !_pendingRequest &&
      !_blockedLocally &&
      (_details ?? widget.conversation).canSend &&
      _repo.capabilities.sendText &&
      _valid;
  bool _lastRecording = false;
  ChatVoiceDraft? _lastVoiceDraft;
  void _audioChanged() {
    // Playback position is rendered by the bubble, not the entire conversation.
    if (_lastRecording == _audio.recording &&
        identical(_lastVoiceDraft, _audio.draft)) {
      return;
    }
    _lastRecording = _audio.recording;
    _lastVoiceDraft = _audio.draft;
    if (mounted) setState(() {});
  }

  late final _session = _preferences.sessionRevision;
  StreamSubscription<dynamic>? _activity;
  StreamSubscription<ChatReverbSignal>? _realtime;
  ChatReverbService? _reverb;
  Animation<double>? _covered;
  Timer? _liveRead;

  /// Stories found gone when tapped; their bubbles show "Story unavailable".
  final _goneStories = <String>{};
  bool _openingStory = false;
  Future<void> _openStory(int id) async {
    if (_openingStory) return;
    _openingStory = true;
    try {
      await openSharedStory(
        context,
        id,
        load: widget.loadStory,
        onUnavailable: () {
          if (mounted) setState(() => _goneStories.add('$id'));
        },
      );
    } finally {
      _openingStory = false;
    }
  }

  /// One timer for the earliest `story_expires_at` among loaded story replies,
  /// so their label flips to "Story unavailable" on time. Expiry doesn't
  /// touch the message, so no fetch or event would do it.
  Timer? _storyExpiry;
  DateTime? _storyExpiryAt;
  DateTime _now() => widget.now?.call() ?? DateTime.now();
  void _scheduleStoryExpiry(Iterable<ChatMessage> messages) {
    final now = _now();
    DateTime? next;
    for (final message in messages) {
      final at = message.storyExpiresAt;
      if (message.isDeleted ||
          message.story == null ||
          _goneStories.contains(message.story!.id) ||
          at == null ||
          !at.isAfter(now)) {
        continue;
      }
      if (next == null || at.isBefore(next)) next = at;
    }
    final scheduled = _storyExpiryAt;
    if (next == scheduled ||
        next != null && scheduled != null && next.isAtSameMomentAs(scheduled)) {
      return;
    }
    _storyExpiry?.cancel();
    _storyExpiryAt = next;
    if (next == null) return;
    // A little past the instant, so `now.isBefore(expiresAt)` is false.
    _storyExpiry = Timer(
      next.difference(now) + const Duration(milliseconds: 20),
      () {
        _storyExpiryAt = null;
        if (mounted) setState(() {});
      },
    );
  }

  void _visibility(AnimationStatus _) => _bindConversation();
  void _bindConversation() {
    if (!mounted || !_valid) return;
    final visible = ModalRoute.of(context)?.isCurrent != false;
    _reverb?.conversation(
      this,
      visible && !_pendingRequest && !_blockedLocally
          ? (_details ?? widget.conversation)
          : null,
    );
  }

  void _presenceChanged() {
    if (mounted && _valid) setState(() {});
  }

  void _serverEvent(ChatReverbSignal signal) {
    if (!mounted || !_valid || signal.session != _session) return;
    if (signal.name == 'reconcile') {
      chatLoadDiagnostic('reverb_reconciliation');
      unawaited(_refresh());
      return;
    }
    final event = signal.event;
    if (event is ChatMessageSent &&
        event.message.conversationId == widget.conversation.id) {
      final followLatest = !_scroll.hasClients || _scroll.offset < 100;
      _list.appendConfirmed(event.message, session: _session);
      if (followLatest) _bottom();
      _liveRead?.cancel();
      _liveRead = Timer(const Duration(milliseconds: 180), () {
        if (mounted && _valid && ModalRoute.of(context)?.isCurrent != false) {
          unawaited(_refresh());
        }
      });
    } else if (event is ChatMessageUpdated &&
        event.message.conversationId == widget.conversation.id) {
      _applyEdited(event.message);
    } else if (event is ChatMessagesRead &&
        event.conversationId == widget.conversation.id) {
      final user =
          widget.currentUserId ??
          context.read<CurrentUserCubit?>()?.state.profile?.id;
      if (user == null) return;
      for (final message in event.apply(
        _list.state.items,
        currentUserId: user,
      )) {
        _list.appendConfirmed(message, session: _session);
      }
    }
  }

  /// Replaces an edited message and its text in loaded quotes.
  void _applyEdited(ChatMessage message) {
    if (!mounted || !_valid) return;
    final items = _list.state.items;
    if (items.any((item) => item.id == message.id)) {
      _list.appendConfirmed(message, session: _session);
    } else if (_list.state.loading) {
      // The page being loaded may still carry the old text.
      unawaited(_refresh());
    }
    for (final item in items) {
      final quote = item.replyTo;
      if (quote?.id == message.id && quote!.body != message.text) {
        _list.appendConfirmed(
          item.copyWith(replyTo: ChatLastMessage.edited(quote, message.text)),
          session: _session,
        );
      }
    }
    if (_composer.state.replyTo?.id == message.id) _composer.setReply(message);
  }

  StreamSubscription<dynamic>? _history;

  /// Ends an edit whose message was deleted meanwhile.
  void _historyChanged(ChatListState<ChatMessage> state) {
    final id = _composer.state.editing?.id;
    if (id != null && state.items.any((m) => m.id == id && m.isDeleted)) {
      _composer.cancelEdit();
    }
  }

  bool _refreshing = false, _refreshAgain = false;
  ChatConversation? _details;
  String? _detailError;
  bool _loadingDetails = false;
  int _headerEpoch = 0;
  DateTime? _changesSince;
  String? _syncError;
  bool get _valid =>
      _preferences.hasSession && _session == _preferences.sessionRevision;
  @override
  void initState() {
    super.initState();
    _text.text = _composer.state.draft;
    // A reopened history may include older pages. Reconcile their edits and
    // tombstones through updated_since, not just the newest REST page.
    _changesSince = ChatHistoryCache.instance.read<DateTime>((
      _historyKey,
      'changes_since',
    ));
    if (_changesSince == null) {
      for (final message in _list.state.items) {
        final updated = message.updatedAt;
        if (updated != null &&
            (_changesSince == null || updated.isAfter(_changesSince!))) {
          _changesSince = updated;
        }
      }
    }
    _history = _list.stream.listen(_historyChanged);
    _audio.addListener(_audioChanged);
    _preferences.addListener(_sessionChanged);
    _hidden.addListener(_hiddenChanged);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  void _sessionChanged() {
    _text.clear();
    _expandedMessageId = null;
    _details = null;
    _detailError = null;
    _changesSince = null;
    _headerEpoch++;
    _syncError = null;
    _pendingMedia = null;
    _selections.clear();
    _mediaError = null;
    _uploadCancel.cancel();
    _typingCooldown?.cancel();
    _typingIdle?.cancel();
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reverb = ChatReverbScope.maybeOf(context);
    if (!identical(reverb, _reverb)) {
      _reverb?.conversation(this, null);
      _reverb?.removeListener(_presenceChanged);
      unawaited(_realtime?.cancel() ?? Future.value());
      _reverb = reverb;
      _realtime = reverb?.signals.listen(_serverEvent);
      reverb?.addListener(_presenceChanged);
    }
    final calls = context.read<CallCubit?>();
    if (!identical(calls, _calls)) {
      unawaited(_callStates?.cancel() ?? Future.value());
      _calls = calls;
      _callStates = calls?.stream.listen(_callChanged);
      if (calls?.live == true) unawaited(_audio.pause());
    }
    final covered = ModalRoute.of(context)?.secondaryAnimation;
    if (!identical(covered, _covered)) {
      _covered?.removeStatusListener(_visibility);
      _covered = covered;
      covered?.addStatusListener(_visibility);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _bindConversation());
    if (!_openReadStarted) {
      _openReadStarted = true;
      // Read at open, not after history: leaving early must not skip it.
      if (widget.markReadOnOpen) {
        unawaited(_markRead().then<void>((_) {}, onError: (Object _) {}));
      }
    }
    _activity ??= PushNotificationsScope.maybeOf(context)?.service.activities
        .listen((event) {
          if (_valid &&
              event.sessionRevision == _session &&
              WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed) {
            unawaited(_refresh());
          }
        });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _valid) {
      if (_calls?.live != true) _audio.resume();
      unawaited(_refresh());
    } else {
      _typingCooldown?.cancel();
      _typingIdle?.cancel();
      _typingCooldown = null;
      _typingIdle = null;
      unawaited(_sendTyping(false));
      unawaited(_audio.pause());
    }
  }

  CallCubit? _calls;
  StreamSubscription<CallState>? _callStates;

  /// A call takes the microphone and speaker: voice notes stop, and a
  /// recording is kept as a draft.
  void _callChanged(CallState state) {
    if (!mounted) return;
    if (state is CallLive) {
      unawaited(_audio.pause());
    } else if (WidgetsBinding.instance.lifecycleState !=
        AppLifecycleState.paused) {
      _audio.resume();
    }
  }

  Future<void> _onlineAgain() async {
    if (!mounted) return;
    ChatReverbScope.maybeOf(context)?.reconnectNow();
    await _refresh();
  }

  Future<void> _refresh() async {
    if (!_valid) return;
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    _refreshAgain = false;
    final headerEpoch = _headerEpoch;
    final history = _list.load();
    try {
      final repository = _repo;
      if (repository is ConversationDetailsRepository &&
          repository.capabilities.detail) {
        if (mounted) setState(() => _loadingDetails = true);
        try {
          final details = await (repository as ConversationDetailsRepository)
              .conversation(widget.conversation.id);
          if (mounted && _valid && headerEpoch == _headerEpoch) {
            _assignConversation(details);
            _detailError = null;
          }
        } catch (_) {
          if (mounted && _valid && headerEpoch == _headerEpoch) {
            setState(
              () => _detailError = context.l10n.unableLoadConversationRetry,
            );
          }
        } finally {
          if (mounted) setState(() => _loadingDetails = false);
        }
      }
      if (!_valid || !mounted) return;
      await history;
      if (!mounted || !_valid) return;
      if (_valid &&
          _list.state.error == null &&
          _repo is ChatOperationsRepository) {
        DateTime? anchor;
        for (final message in _list.state.items) {
          final updated = message.updatedAt;
          if (updated != null && (anchor == null || updated.isAfter(anchor))) {
            anchor = updated;
          }
        }
        final since = _changesSince;
        if (since != null) {
          try {
            String? next;
            final pages = <String?>{};
            do {
              if (WidgetsBinding.instance.lifecycleState != null &&
                  WidgetsBinding.instance.lifecycleState !=
                      AppLifecycleState.resumed) {
                return;
              }
              if (!pages.add(next)) throw const FormatException();
              final changes = await (_repo as ChatOperationsRepository)
                  .messageChanges(
                    widget.conversation.id,
                    updatedSince: since,
                    continuation: next,
                  );
              if (!mounted || !_valid) return;
              for (final item in changes.items) {
                _list.appendConfirmed(item, session: _session);
                if (item.isDeleted && _audio.currentMessageId == item.id) {
                  unawaited(_audio.stopPlayback());
                }
                if (_composer.state.replyTo?.id == item.id) {
                  _composer.setReply(item);
                }
              }
              next = changes.continuation;
            } while (next != null);
            if (mounted) setState(() => _syncError = null);
            _changesSince = anchor ?? since;
          } catch (_) {
            if (mounted && _valid && headerEpoch == _headerEpoch) {
              setState(
                () => _syncError =
                    context.l10n.unableSynchronizeMessageUpdatesRetry,
              );
            }
          }
        } else {
          _changesSince = anchor;
        }
      }
      if (_changesSince != null) {
        ChatHistoryCache.instance.write(
          (_historyKey, 'changes_since'),
          _changesSince!,
          _session,
        );
      }
      if (_valid && _list.state.error == null && _repo.capabilities.read) {
        if (ModalRoute.of(context)?.isCurrent != false &&
            (WidgetsBinding.instance.lifecycleState == null ||
                WidgetsBinding.instance.lifecycleState ==
                    AppLifecycleState.resumed)) {
          final result = await _markRead();
          if (result != null &&
              mounted &&
              _valid &&
              headerEpoch == _headerEpoch) {
            _assignConversation(result);
            if (_requestResolved && _details?.isAccepted == true) {
              widget.onRequestResolved?.call(_details!, true);
            }
          }
        }
      }
    } catch (_) {
      // Reading the conversation must survive a failed read-receipt mutation.
    } finally {
      _refreshing = false;
      if (_refreshAgain &&
          mounted &&
          _valid &&
          ModalRoute.of(context)?.isCurrent != false) {
        _refreshAgain = false;
        unawaited(_refresh());
      }
    }
  }

  /// Marks the conversation read on [_readRepo] and updates the app badges
  /// even if this screen is popped before the request finishes.
  Future<ChatConversation?> _markRead() async {
    if (!_valid || !_readRepo.capabilities.read) return null;
    final id = widget.conversation.id;
    final push = PushNotificationsScope.maybeOf(context);
    final unread = ChatReverbScope.unreadOf(context);
    final repo = _readRepo;
    final request = repo is ChatOperationsRepository
        ? (repo as ChatOperationsRepository).readConversation(id)
        : repo.markRead(id).then<ChatConversation?>((_) => null);
    unawaited(unread?.trackRead(id, request));
    final result = await request;
    if (_valid) push?.refreshCount(invalidate: true);
    return result;
  }

  void _bottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
  });
  Future<void> _receivedSentMessage(ChatMessage message) async {
    if (!mounted || !_valid) return;
    unawaited(
      NotificationSoftAsk.maybeShow(
        context,
        NotificationPromptTrigger.firstChatMessage,
      ),
    );
    final followLatest = !_scroll.hasClients || _scroll.offset < 100;
    _list.appendConfirmed(message, session: _session);
    if (followLatest) _bottom();
    await _list.load();
    if (!mounted || !_valid) return;
    // A pending older REST response must not discard this confirmed send;
    // equally, never overwrite newer server receipts or a deletion with Sent.
    if (!_list.state.items.any((item) => item.id == message.id)) {
      _list.appendConfirmed(message, session: _session);
    }
    if (followLatest) _bottom();
  }

  @override
  void dispose() {
    _covered?.removeStatusListener(_visibility);
    _liveRead?.cancel();
    unawaited(_history?.cancel() ?? Future.value());
    _storyExpiry?.cancel();
    _reverb?.removeListener(_presenceChanged);
    _reverb?.conversation(this, null);
    unawaited(_realtime?.cancel() ?? Future.value());
    _typingCooldown?.cancel();
    _typingIdle?.cancel();
    unawaited(_sendTyping(false));
    _uploadCancel.cancel();
    _uploader?.close();
    unawaited(_callStates?.cancel() ?? Future.value());
    _audio.removeListener(_audioChanged);
    _audio.dispose();
    _hidden.removeListener(_hiddenChanged);
    _highlightTimer?.cancel();
    _preferences.removeListener(_sessionChanged);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_activity?.cancel() ?? Future<void>.value());
    unawaited(_composer.close());
    unawaited(_list.close());
    _text.dispose();
    _textFocus.dispose();
    if (_changesSince != null) {
      ChatHistoryCache.instance.write(
        (_historyKey, 'changes_since'),
        _changesSince!,
        _session,
      );
    }
    if (_scroll.hasClients) {
      ChatHistoryCache.instance.write(
        (_historyKey, 'scroll'),
        _scroll.offset.clamp(0, double.infinity),
        _session,
      );
    }
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user =
        widget.currentUserId ??
        context.watch<CurrentUserCubit?>()?.state.profile?.id;
    final participant = (_details ?? widget.conversation).participant;
    final blocks = context.watch<BlockCubit?>()?.state;
    if (_lastLocalBlock != _blockedLocally) {
      _lastLocalBlock = _blockedLocally;
      WidgetsBinding.instance.addPostFrameCallback((_) => _bindConversation());
    }
    final presenceLabel = chatPresenceLabel(
      _details ?? widget.conversation,
      blocked:
          blocks?.isBlocked(participant.id) == true ||
          blocks?.pending.contains(participant.id) == true,
      typing: _reverb?.typing == true,
      memberOnline: _reverb?.memberOnline(participant.id) == true,
    );
    return PopScope<Object?>(
      canPop:
          _allowPop ||
          !_valid ||
          (!_requestBusy &&
              !_uploading &&
              !_sendingSelections &&
              _selections.isEmpty &&
              !_audio.recording &&
              _audio.draft == null &&
              _pendingMedia == null),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_leaveDraft());
      },
      child: Scaffold(
        backgroundColor: DarkColors.backgroundColor,
        body: SafeArea(
          child: !_valid
              ? Column(
                  children: [
                    const BackButtonWidget(),
                    Expanded(
                      child: Center(
                        child: Text(context.l10n.signInAgainUseMessaging),
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Row(
                        children: [
                          const BackButtonWidget(),
                          const SizedBox(width: 10),
                          InkWell(
                            key: const ValueKey(
                              'conversation-participant-profile',
                            ),
                            customBorder: const CircleBorder(),
                            onTap:
                                participant.isBlocked == true ||
                                    int.tryParse(participant.id) == null
                                ? null
                                : () =>
                                      openUserProfile(context, participant.id),
                            child: HomeUserAvatar(
                              url: participant.avatarUrl,
                              size: 40,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: _showDetails,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    participant.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (presenceLabel != null)
                                    Text(
                                      presenceLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          ChatCallButton(
                            conversation: _details ?? widget.conversation,
                          ),
                          IconButton(
                            tooltip: context.l10n.conversationOptions,
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(44),
                              maximumSize: const Size.square(44),
                              backgroundColor: const Color(0xFF151515),
                              side: const BorderSide(color: Colors.white12),
                              shape: const CircleBorder(),
                            ),
                            icon: const Icon(Icons.more_vert, size: 22),
                            onPressed: _options,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: BlocBuilder<ChatComposerCubit, ChatComposerState>(
                        bloc: _composer,
                        builder: (context, outbox) =>
                            BlocBuilder<
                              ChatListCubit<ChatMessage>,
                              ChatListState<ChatMessage>
                            >(
                              bloc: _list,
                              builder: (context, state) {
                                // Wire adapter returns server-authoritative chronological ordering.
                                final hidden = _hidden.ids(user);
                                final items = outbox.pendingEdits.isEmpty
                                    ? state.items
                                    : state.items.map(outbox.withEdit).toList();
                                final messages = [
                                  ...outbox.localMessages.reversed,
                                  ...items.reversed.where(
                                    (m) => !hidden.contains(m.id),
                                  ),
                                ];
                                final byId = {for (final m in items) m.id: m};
                                final liveCall = watchLiveCall(
                                  context,
                                  widget.conversation.id,
                                );
                                final deletedIds = {
                                  ...state.items
                                      .where((m) => m.isDeleted)
                                      .map((m) => m.id),
                                  ...hidden,
                                };
                                _scheduleStoryExpiry(state.items);
                                return NotificationListener<ScrollNotification>(
                                  onNotification: (event) {
                                    ChatHistoryCache.instance.write(
                                      (_historyKey, 'scroll'),
                                      event.metrics.pixels.clamp(
                                        0,
                                        double.infinity,
                                      ),
                                      _session,
                                    );
                                    if (event.metrics.extentAfter < 120 &&
                                        !state.loading &&
                                        state.continuation != null) {
                                      unawaited(_list.load(more: true));
                                    }
                                    return false;
                                  },
                                  child: ChatPullToRefresh(
                                    onRefresh: _refresh,
                                    builder: (context, refreshGap) => Align(
                                      alignment: Alignment.topCenter,
                                      child: ListView.builder(
                                        shrinkWrap: true,
                                        controller: _scroll,
                                        reverse: true,
                                        physics: const BouncingScrollPhysics(
                                          parent:
                                              AlwaysScrollableScrollPhysics(),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 12,
                                        ),
                                        itemCount:
                                            messages.length +
                                            2 +
                                            (_pendingMedia != null ? 1 : 0) +
                                            (liveCall != null ? 1 : 0),
                                        itemBuilder: (context, itemIndex) {
                                          if (liveCall != null &&
                                              itemIndex == 0) {
                                            return Align(
                                              alignment: liveCall.outgoing
                                                  ? Alignment.centerRight
                                                  : Alignment.centerLeft,
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 7,
                                                    ),
                                                child: ChatLiveCallCard(
                                                  call: liveCall,
                                                ),
                                              ),
                                            );
                                          }
                                          final listIndex =
                                              itemIndex -
                                              (liveCall != null ? 1 : 0);
                                          final pending = _pendingMedia;
                                          if (pending != null &&
                                              listIndex == 0) {
                                            return ChatPendingMediaBubble(
                                              media: pending,
                                              sending:
                                                  _uploading ||
                                                  _sendingSelections,
                                              progress: _uploadProgress,
                                              onCancel:
                                                  _uploading &&
                                                      pending.readyId == null
                                                  ? _cancelUpload
                                                  : null,
                                              onRetry: () => unawaited(
                                                _selections.isNotEmpty
                                                    ? _sendSelections()
                                                    : _sendPendingMedia(),
                                              ),
                                              error: _pendingError,
                                              onDiscard:
                                                  _uploading ||
                                                      _sendingSelections
                                                  ? null
                                                  : _discardMedia,
                                            );
                                          }
                                          final index =
                                              listIndex -
                                              (pending != null ? 1 : 0);
                                          if (index == messages.length + 1) {
                                            return refreshGap;
                                          }
                                          if (index == messages.length) {
                                            if ((_loadingDetails ||
                                                    state.loading) &&
                                                messages.isEmpty &&
                                                !state.hasLoaded) {
                                              return const ChatHistorySkeleton();
                                            }
                                            if (_syncError != null) {
                                              return ErrorRetryView(
                                                message: _syncError!,
                                                onRetry: _refresh,
                                              );
                                            }
                                            if (_detailError != null) {
                                              return ErrorRetryView(
                                                message: _detailError!,
                                                onRetry: _refresh,
                                              );
                                            }
                                            if (state.loadingMore) {
                                              return const Padding(
                                                padding: EdgeInsets.all(20),
                                                child: Center(
                                                  child: AppSpinner(),
                                                ),
                                              );
                                            }
                                            if (state.error != null) {
                                              return ErrorRetryView(
                                                message: state.error!,
                                                onRetry: _refresh,
                                              );
                                            }
                                            return messages.isEmpty &&
                                                    liveCall == null &&
                                                    _pendingMedia == null
                                                ? Center(
                                                    child: Text(
                                                      context
                                                          .l10n
                                                          .noMessagesYet,
                                                      style: TextStyle(
                                                        color: Colors.white60,
                                                      ),
                                                    ),
                                                  )
                                                : const SizedBox.shrink();
                                          }
                                          final message = messages[index];
                                          final previous =
                                              index + 1 < messages.length
                                              ? messages[index + 1].createdAt
                                              : null;
                                          final date = message.createdAt
                                              ?.toLocal();
                                          final showDate =
                                              date != null &&
                                              (previous == null ||
                                                  !DateUtils.isSameDay(
                                                    date,
                                                    previous.toLocal(),
                                                  ));
                                          return Column(
                                            key: ValueKey(message.id),
                                            children: [
                                              if (showDate)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        vertical: 18,
                                                      ),
                                                  child: Text(
                                                    DateUtils.isSameDay(
                                                          date,
                                                          DateTime.now(),
                                                        )
                                                        ? context.l10n.today
                                                        : DateUtils.isSameDay(
                                                            date,
                                                            DateTime.now()
                                                                .subtract(
                                                                  const Duration(
                                                                    days: 1,
                                                                  ),
                                                                ),
                                                          )
                                                        ? context.l10n.yesterday
                                                        : MaterialLocalizations.of(
                                                            context,
                                                          ).formatMediumDate(
                                                            date,
                                                          ),
                                                    style: const TextStyle(
                                                      color: Colors.white54,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ),
                                              ChatSwipeToReply(
                                                key: _messageKey(message.id),
                                                enabled: _canReplyTo(message),
                                                onReply: () =>
                                                    _startReply(message),
                                                child: AnimatedContainer(
                                                  duration: const Duration(
                                                    milliseconds: 350,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        _highlightId ==
                                                            message.id
                                                        ? DarkColors
                                                              .primaryColor
                                                              .withValues(
                                                                alpha: .25,
                                                              )
                                                        : Colors.transparent,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                  ),
                                                  child: GestureDetector(
                                                    onLongPress: () =>
                                                        _messageOptions(
                                                          message,
                                                          user,
                                                        ),
                                                    child: ChatMessageBubble(
                                                      message: message,
                                                      detailsExpanded:
                                                          _expandedMessageId ==
                                                          message.id,
                                                      onDetailsTap: () => setState(
                                                        () => _expandedMessageId =
                                                            _expandedMessageId ==
                                                                message.id
                                                            ? null
                                                            : message.id,
                                                      ),
                                                      onRetry:
                                                          message.delivery ==
                                                              ChatDelivery
                                                                  .failed
                                                          ? () => _retryMessage(
                                                              message,
                                                            )
                                                          : null,
                                                      audio: _audio,
                                                      deletedMessageIds:
                                                          deletedIds,
                                                      onOpenStory: _openStory,
                                                      now: _now(),
                                                      unavailableStoryIds:
                                                          _goneStories,
                                                      replySenderName: (id) =>
                                                          _replyName(
                                                            id,
                                                            user,
                                                            participant.name,
                                                          ),
                                                      replyOriginal:
                                                          byId[message
                                                              .replyTo
                                                              ?.id],
                                                      onQuoteTap:
                                                          message.replyTo?.id ==
                                                              null
                                                          ? null
                                                          : () =>
                                                                _jumpToMessage(
                                                                  message
                                                                      .replyTo!
                                                                      .id!,
                                                                ),
                                                      outgoing:
                                                          message.id.startsWith(
                                                            'local-',
                                                          ) ||
                                                          (user != null &&
                                                              user.isNotEmpty &&
                                                              message.senderId ==
                                                                  user),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      // Do not keep outgoing controls/composer interactive during a fade.
                      layoutBuilder: (child, _) => child ?? const SizedBox(),
                      child: _pendingRequest
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ChatNetworkBanner(onReconnect: _onlineAgain),
                                ChatPendingRequestControls(
                                  key: const ValueKey(
                                    'pending-request-controls',
                                  ),
                                  accepting: _accepting,
                                  error: _requestError,
                                  onAccept:
                                      _requestBusy ||
                                          !_repo.capabilities.requestActions
                                      ? null
                                      : _acceptRequest,
                                  onDecline:
                                      _requestBusy ||
                                          !_repo.capabilities.requestActions
                                      ? null
                                      : _declineRequest,
                                ),
                              ],
                            )
                          : ChatComposer(
                              key: const ValueKey('accepted-chat-composer'),
                              topAccessory: ChatNetworkBanner(
                                onReconnect: _onlineAgain,
                                margin: const EdgeInsets.only(bottom: 8),
                              ),
                              composer: _composer,
                              text: _text,
                              focusNode: _textFocus,
                              replySenderName: (id) =>
                                  _replyName(id, user, participant.name),
                              onSaveEdit: () => unawaited(_saveEdit()),
                              attachmentAnchor: _attachmentAnchor,
                              audio: _audio,
                              canSend: _canSend,
                              disabledReason:
                                  (_details ?? widget.conversation).isBlocked ==
                                      true
                                  ? context.l10n.messagingBlockedConversation
                                  : (_details ?? widget.conversation)
                                            .isAccepted ==
                                        false
                                  ? context
                                        .l10n
                                        .acceptRequestFromMessageRequestsBefore
                                  : context.l10n.sendingCurrentlyUnavailable,
                              uploading: _uploading || _sendingSelections,
                              onSendAttachments: () =>
                                  unawaited(_sendSelections()),
                              selectedMediaTray: _selections.isEmpty
                                  ? null
                                  : ChatSelectedMediaTray(
                                      items: _selections.items,
                                      showSendButton: false,
                                      showUploadIndicator: false,
                                      sending: _uploading || _sendingSelections,
                                      progress: _uploadProgress,
                                      onRemove: _removeSelection,
                                      onSend: () =>
                                          unawaited(_sendSelections()),
                                    ),
                              onAttachment: _attachments,
                              onTyped: _typed,
                              onSendVoice: _sendVoice,
                              mediaError: _mediaError,
                            ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  void _assignConversation(ChatConversation value) {
    if (_details?.isAccepted == true && value.isAccepted != true) return;
    final pending = _pendingRequest;
    setState(() {
      _details = value.withSending(
        value.isBlocked == false &&
            (value.isAccepted == true ||
                (!widget.receivedRequest && widget.conversation.canSend)),
      );
      _composer.setConversation(_details!);
    });
    if (pending && value.isAccepted == true && !_requestResolved) {
      _requestResolved = true;
      widget.onRequestResolved?.call(_details!, true);
    }
    _bindConversation();
  }

  Future<void> _acceptRequest() async {
    if (!_valid || !_pendingRequest || _requestBusy) return;
    setState(() {
      _requestBusy = true;
      _accepting = true;
      _requestError = null;
    });
    _headerEpoch++;
    try {
      final ChatConversation result;
      if (_repo case ConversationRequestRepository requests) {
        result = await requests.acceptRequest(widget.conversation.id);
      } else {
        await _repo.resolveRequest(widget.conversation.id, accept: true);
        if (!_valid || !mounted) return;
        if (_repo case ConversationDetailsRepository details) {
          result = await details.conversation(widget.conversation.id);
        } else {
          throw StateError(
            'Acceptance requires an authoritative conversation response.',
          );
        }
      }
      if (!mounted || !_valid) return;
      if (result.id != widget.conversation.id || result.isAccepted != true) {
        throw StateError('Acceptance not confirmed.');
      }
      _assignConversation(result);
      unawaited(_refresh());
    } catch (_) {
      if (mounted && _valid) {
        setState(
          () => _requestError = context.l10n.unableAcceptRequestTryAgainOr,
        );
      }
    } finally {
      if (mounted && _valid) {
        setState(() {
          _requestBusy = false;
          _accepting = false;
        });
      }
    }
  }

  Future<void> _declineRequest() async {
    if (!_valid || !_pendingRequest || _requestBusy || _requestDialogOpen) {
      return;
    }
    _requestDialogOpen = true;
    final toast = TravibeToast.of(context);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => ChatDeclineRequestDialog(
          onConfirm: () async {
            if (!_valid || !_pendingRequest || _requestBusy) {
              throw StateError('Session changed');
            }
            setState(() => _requestBusy = true);
            _headerEpoch++;
            try {
              await _repo.resolveRequest(widget.conversation.id, accept: false);
              if (!mounted || !_valid) throw StateError('Session changed');
              _requestResolved = true;
              unawaited(
                ChatReverbScope.unreadOf(context)?.refresh() ?? Future.value(),
              );
              PushNotificationsScope.maybeOf(
                context,
              )?.refreshCount(invalidate: true);
              widget.onRequestResolved?.call(
                _details ?? widget.conversation,
                false,
              );
            } finally {
              if (mounted && _valid) setState(() => _requestBusy = false);
            }
          },
        ),
      );
      if (confirmed == true && mounted && _valid) {
        Navigator.of(context).pop();
        toast.present(
          TravibeToastData.info(context.l10n.messageRequestDeclined),
        );
      }
    } finally {
      _requestDialogOpen = false;
    }
  }

  Future<void> _leaveDraft() async {
    if (_requestBusy) {
      _notice(context.l10n.waitRequestUpdateFinish);
      return;
    }

    if (_uploading || _sendingSelections) {
      _notice(context.l10n.waitAttachmentUploadFinish);
      return;
    }
    if (_managing) return;
    _managing = true;
    try {
      if (await _confirm(
            context.l10n.discardAttachment,
            context.l10n.unsentRecordingOrAttachmentWillDiscarded,
          ) &&
          mounted) {
        setState(() => _allowPop = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop();
        });
      }
    } finally {
      _managing = false;
    }
  }

  Future<bool> _confirm(
    String title,
    String description, {
    bool destructive = true,
  }) => showGlassConfirmDialog(
    context,
    title: title,
    message: description,
    confirmLabel: context.l10n.commonConfirm,
    destructive: destructive,
  );
  void _notice(String message) {
    if (mounted && _valid) {
      TravibeToast.show(context, TravibeToastData.info(message));
    }
  }

  Future<void> _retryMessage(ChatMessage message) async {
    if (!_valid || !_canSend || _retryBusy) return;
    _retryBusy = true;
    try {
      if (_composer.retryNeedsConfirmation(message.id)) {
        await _refresh();
        if (!mounted || !_valid) return;
        if (_composer.reconcileUnknown(message.id, _list.state.items)) return;
        // Text/body/time similarity cannot prove correlation without a server
        // client reference. Only an explicit choice may repeat an unknown send.
        if (!await _confirm(
          context.l10n.deliveryUnknown,
          context.l10n.historyRefreshedButSendCannotIdentified,
          destructive: false,
        )) {
          return;
        }
      }
      if (_valid) await _composer.retry(message.id);
    } finally {
      _retryBusy = false;
    }
  }

  Future<void> _showDetails() async {
    if (_managing || !_valid) return;
    if (_audio.recording) {
      _notice(context.l10n.finishOrCancelRecordingBeforeOpening);
      return;
    }
    _managing = true;
    try {
      final screen = chatRouteScope(
        context,
        ConversationDetailsScreen(
          conversation: _details ?? widget.conversation,
          messages: _list,
          onRefresh: _refresh,
          onMute: _repo is ChatOperationsRepository ? _toggleMute : null,
          onAction: _userAction,
        ),
      );
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => screen),
      );
    } finally {
      _managing = false;
    }
  }

  Future<void> _userAction(ChatOption option) async {
    await chatUserAction(context, _details ?? widget.conversation, option);
    if (mounted && _valid && option == ChatOption.block) {
      _bindConversation();
      await _refresh();
    }
  }

  Future<void> _toggleMute() async {
    if (!_valid || _repo is! ChatOperationsRepository) return;
    try {
      final result = await (_repo as ChatOperationsRepository).setMuted(
        widget.conversation.id,
        (_details ?? widget.conversation).isMuted != true,
      );
      if (!mounted || !_valid) return;
      _headerEpoch++;
      setState(() {
        _details = result.withSending(
          (result.isAccepted == true || _canSend) && result.isBlocked == false,
        );
        _composer.setConversation(_details!);
      });
    } catch (_) {
      _notice(context.l10n.unableUpdateConversationRetry);
    }
  }

  Future<void> _options() async {
    if (_managing || _requestBusy || _requestDialogOpen || !_valid) return;
    _managing = true;
    try {
      final operation = await showOptionsSheet<ChatOption>(
        context,
        builder: (_) => ChatOptionsSheet(canDelete: _repo.capabilities.remove),
      );
      if (!mounted || !_valid || operation == null) return;
      if (operation == ChatOption.delete) {
        if (_composer.state.sending ||
            _uploading ||
            _sendingSelections ||
            _audio.recording ||
            _audio.draft != null ||
            _pendingMedia != null ||
            _selections.isNotEmpty) {
          _notice(context.l10n.finishOrCancelCurrentSendOr);
          return;
        }
        final deleted = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => ChatDeclineRequestDialog(
            title: context.l10n.deleteChat,
            description: context.l10n.willRemoveChatFromMessages,
            confirmLabel: context.l10n.commonDelete,
            failureMessage: context.l10n.unableDeleteChatTryAgain,
            onConfirm: () async {
              if (!_valid) throw const FormatException('Session changed.');
              await _repo.remove(widget.conversation.id);
              if (!_valid) throw const FormatException('Session changed.');
            },
          ),
        );
        if (!mounted || !_valid || deleted != true) return;
        // Parent inbox updates only after the successful mutation, not dialog entry.
        _allowPop = true;
        setState(() {});
        widget.onDeleted?.call();
        Navigator.pop(context);
      } else {
        await chatUserAction(
          context,
          _details ?? widget.conversation,
          operation,
        );
      }
    } finally {
      _managing = false;
    }
  }

  static String _replyName(String senderId, String? user, String name) =>
      user != null && user.isNotEmpty && senderId == user
      ? L10n.current.commonYou
      : name;

  bool _canReplyTo(ChatMessage message) =>
      _canSend &&
      _repo is ChatOperationsRepository &&
      !message.id.startsWith('local-') &&
      !message.isDeleted &&
      message.delivery != ChatDelivery.failed &&
      message.delivery != ChatDelivery.sending;

  void _startReply(ChatMessage message) {
    if (!_canReplyTo(message)) return;
    _composer.cancelEdit();
    _composer.setReply(message);
    _textFocus.requestFocus();
  }

  /// My own sent text, within the backend's edit window.
  bool _canEdit(ChatMessage message, String? user) {
    final sent = message.createdAt;
    return _canSend &&
        _composer.editRepository != null &&
        user != null &&
        user.isNotEmpty &&
        message.senderId == user &&
        message.kind == ChatMessageKind.text &&
        !message.isDeleted &&
        sent != null &&
        _now().difference(sent) < chatEditWindow;
  }

  void _startEdit(ChatMessage message) {
    if (_uploading ||
        _sendingSelections ||
        _selections.isNotEmpty ||
        _pendingMedia != null ||
        _audio.recording ||
        _audio.draft != null) {
      _notice(context.l10n.finishOrDiscardCurrentAttachmentFirst);
      return;
    }
    _composer.startEdit(message);
    _textFocus.requestFocus();
  }

  Future<void> _saveEdit() async {
    if (!_canSend) return;
    // Taken now: a failure must still show after leaving the chat.
    final toast = TravibeToast.of(context);
    final error = await _composer.saveEdit();
    if (error == null) return;
    toast.present(TravibeToastData.error(error));
    // After a timeout the server may have applied the edit anyway.
    if (mounted && _valid) unawaited(_refresh());
  }

  Future<void> _messageOptions(ChatMessage message, String? user) async {
    if (message.id.startsWith('local-') ||
        !_valid ||
        _managing ||
        message.isDeleted) {
      return;
    }
    final mine = user != null && user.isNotEmpty && message.senderId == user;
    final operations = _repo is ChatOperationsRepository;
    final actions = {
      if (message.kind == ChatMessageKind.text && message.text.isNotEmpty)
        ChatMessageAction.copy,
      if (_canEdit(message, user)) ChatMessageAction.edit,
      if (user != null && user.isNotEmpty) ChatMessageAction.deleteForMe,
      // The server refuses to delete call entries for everyone.
      if (mine && operations && message.kind != ChatMessageKind.call)
        ChatMessageAction.deleteForEveryone,
      if (!mine &&
          message.kind != ChatMessageKind.call &&
          user != null &&
          user.isNotEmpty &&
          operations)
        ChatMessageAction.report,
    };
    if (actions.isEmpty) return;
    _managing = true;
    try {
      unawaited(HapticFeedback.mediumImpact());
      final action = await ChatMessageOptionsSheet.show(
        context,
        actions: actions,
      );
      if (!_valid || !mounted || action == null) return;
      switch (action) {
        case ChatMessageAction.copy:
          final toast = TravibeToast.of(context);
          await Clipboard.setData(ClipboardData(text: message.text));
          toast.present(TravibeToastData.info(L10n.current.copied));
        case ChatMessageAction.edit:
          _startEdit(message);
        case ChatMessageAction.deleteForMe:
          if (_audio.currentMessageId == message.id) {
            unawaited(_audio.stopPlayback());
          }
          if (_composer.state.replyTo?.id == message.id) {
            _composer.setReply(null);
          }
          if (_composer.state.editing?.id == message.id) {
            _composer.cancelEdit();
          }
          await _hidden.hide(user, message.id);
        case ChatMessageAction.deleteForEveryone:
          final confirmed = await showGlassConfirmDialog(
            context,
            title: context.l10n.deleteForEveryone,
            message: context.l10n.messageWillRemovedBoth,
            confirmLabel: context.l10n.commonDelete,
          );
          if (!confirmed || !_valid) return;
          await (_repo as ChatOperationsRepository).deleteMessage(message.id);
          if (_audio.currentMessageId == message.id) {
            unawaited(_audio.stopPlayback());
          }
          if (mounted && _valid) {
            _list.appendConfirmed(message.asDeleted(), session: _session);
            await _refresh();
          }
        case ChatMessageAction.report:
          await reportMessageFlow(
            context,
            messageId: message.id,
            repo: _reports,
          );
      }
    } catch (_) {
      _notice(L10n.current.unableChangeMessageRefreshBeforeRetrying);
    } finally {
      _managing = false;
    }
  }

  /// Scrolls to a quoted message, loading older pages until it is found,
  /// then flashes it.
  Future<void> _jumpToMessage(String id) async {
    if (_jumping || !_valid || id.isEmpty) return;
    _jumping = true;
    final user =
        widget.currentUserId ??
        context.read<CurrentUserCubit?>()?.state.profile?.id;
    final animate = !MediaQuery.disableAnimationsOf(context);
    try {
      for (var step = 0; step < 40 && mounted && _valid; step++) {
        if (_hidden.ids(user).contains(id)) break;
        final target = _messageKeys[id]?.currentContext;
        if (target != null && target.mounted) {
          await Scrollable.ensureVisible(
            target,
            alignment: .5,
            duration: animate
                ? const Duration(milliseconds: 250)
                : Duration.zero,
            curve: Curves.easeOut,
          );
          _flash(id);
          return;
        }
        final loaded = _list.state.items.any((m) => m.id == id);
        if (loaded && _scroll.hasClients) {
          final position = _scroll.position;
          if (position.pixels >= position.maxScrollExtent) {
            if (_list.state.continuation == null) break;
            await _list.load(more: true);
          } else {
            await _scroll.animateTo(
              math.min(
                position.pixels + position.viewportDimension * .8,
                position.maxScrollExtent,
              ),
              duration: const Duration(milliseconds: 120),
              curve: Curves.linear,
            );
          }
        } else if (!loaded && _list.state.continuation != null) {
          await _list.load(more: true);
        } else {
          break;
        }
        await WidgetsBinding.instance.endOfFrame;
      }
      if (mounted && _valid) {
        TravibeToast.of(context).present(
          TravibeToastData.info(context.l10n.originalMessageIsntAvailable),
        );
      }
    } finally {
      _jumping = false;
    }
  }

  void _flash(String id) {
    if (!mounted) return;
    _highlightTimer?.cancel();
    setState(() => _highlightId = id);
    _highlightTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _highlightId = null);
    });
  }

  void _typed() {
    if (!_canSend) return;
    if (_typingCooldown == null) {
      unawaited(_sendTyping(_text.text.trim().isNotEmpty));
      _typingCooldown = Timer(
        const Duration(seconds: 2),
        () => _typingCooldown = null,
      );
    }
    _typingIdle?.cancel();
    _typingIdle = Timer(
      const Duration(seconds: 3),
      () => unawaited(_sendTyping(false)),
    );
  }

  Future<void> _sendTyping(bool value) async {
    if (!_valid ||
        _repo is! ChatOperationsRepository ||
        _pendingRequest ||
        !(_details ?? widget.conversation).canSend) {
      return;
    }
    try {
      await (_repo as ChatOperationsRepository).typing(
        widget.conversation.id,
        value,
      );
    } catch (_) {}
  }

  Future<void> _attachments() async {
    if (_picking || _uploading || _sendingSelections || !_valid) return;
    _picking = true;
    try {
      final box =
          _attachmentAnchor.currentContext?.findRenderObject() as RenderBox?;
      if (box == null) return;
      final source = await ChatAttachmentMenu.show(
        context,
        anchor: box.localToGlobal(Offset.zero) & box.size,
        enabled: _canSend && _repo.capabilities.attachments,
      );
      if (source == null || !mounted || !_valid) return;
      if (_pendingMedia != null || _audio.draft != null) {
        _notice(context.l10n.finishOrDiscardCurrentAttachmentFirst);
        return;
      }
      final List<XFile> files;
      if (widget.pickAttachments != null) {
        files = await widget.pickAttachments!(source);
      } else if (source == ImageSource.camera) {
        final picked = await ImagePicker().pickImage(
          source: source,
          imageQuality: 85,
        );
        files = picked == null ? [] : [picked];
      } else {
        files = await ImagePicker().pickMultipleMedia(
          imageQuality: 85,
          limit: 10,
          requestFullMetadata: false,
        );
      }
      if (!mounted || !_valid || files.isEmpty) return;
      final selected = <ChatMediaSelection>[];
      for (final image in files) {
        if (await image.length() > 100 * 1024 * 1024) {
          _notice(L10n.current.chooseMediaSmallerThan100Mb);
          return;
        }
        final bytes = await image.readAsBytes();
        if (!mounted || !_valid) return;
        final mime = _imageMime(bytes) ?? _videoMime(bytes);
        if (mime == null) {
          _notice(context.l10n.chooseSupportedImageOrMp4Mov);
          return;
        }
        if (!mime.startsWith('video/') && bytes.length > 20 * 1024 * 1024) {
          _notice(context.l10n.chooseImagesSmallerThan20Mb);
          return;
        }
        selected.add(
          ChatMediaSelection(
            bytes,
            'chat-media.${mime == 'video/quicktime' ? 'mov' : mime.split('/').last}',
            mime,
            mime.startsWith('video/')
                ? ChatMessageKind.video
                : ChatMessageKind.image,
          ),
        );
      }
      _selections.addAll(selected);
      setState(() => _mediaError = null);
    } catch (error) {
      if (!mounted) return;
      if (await PermissionFlow.handleError(context, error)) return;
      _notice(L10n.current.unableSelectMediaTryAgain);
    } finally {
      _picking = false;
    }
  }

  String? _imageMime(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71) {
      return 'image/png';
    }
    if (bytes.length >= 6 && String.fromCharCodes(bytes.take(3)) == 'GIF') {
      return 'image/gif';
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP') {
      return 'image/webp';
    }
    return null;
  }

  String? _videoMime(Uint8List bytes) {
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.skip(4).take(4)) == 'ftyp') {
      return String.fromCharCodes(bytes.skip(8).take(4)) == 'qt  '
          ? 'video/quicktime'
          : 'video/mp4';
    }
    if (bytes.length >= 4 &&
        bytes[0] == 0x1a &&
        bytes[1] == 0x45 &&
        bytes[2] == 0xdf &&
        bytes[3] == 0xa3) {
      return 'video/webm';
    }
    return null;
  }

  void _sendVoice() {
    final draft = _audio.draft;
    if (draft == null || _uploading || !_canSend) return;
    if (_pendingMedia != null) {
      _notice(context.l10n.finishOrDiscardCurrentAttachmentFirst);
      return;
    }
    // The pending bubble owns the bytes now; the composer returns to text.
    _pendingMedia = ChatMediaSelection(
      draft.bytes,
      'recording.m4a',
      'audio/mp4',
      ChatMessageKind.audio,
      durationMs: draft.durationMs,
    );
    _audio.discardDraft();
    unawaited(_sendPendingMedia());
  }

  void _removeSelection(ChatMediaSelection selection) {
    if (_uploading || _sendingSelections) return;
    _selections.remove(selection);
    if (identical(selection, _pendingMedia)) {
      _pendingMedia = null;
      _pendingError = null;
      _uploader?.close();
      _uploader = null;
    }
    setState(() => _mediaError = null);
  }

  Future<void> _sendSelections() async {
    if (_sendingSelections || _uploading || !_canSend) return;
    setState(() => _sendingSelections = true);
    try {
      while (mounted && _valid && _selections.isNotEmpty) {
        _pendingMedia ??= _selections.first;
        await _sendPendingMedia();
        if (_pendingMedia != null || _uploadCancelled) {
          break; // Failed/cancelled item; remaining order retained.
        }
      }
    } finally {
      if (mounted) setState(() => _sendingSelections = false);
    }
  }

  /// Cancels the in-flight upload (only offered before the media is ready).
  void _cancelUpload() {
    final media = _pendingMedia;
    if (!_uploading || media == null || media.readyId != null) return;
    _uploadCancelled = true;
    _uploadCancel.cancel();
  }

  void _dropCancelledMedia(ChatMediaSelection media) {
    setState(() {
      _selections.remove(media);
      if (identical(_pendingMedia, media)) _pendingMedia = null;
      _uploadProgress = null;
      _mediaError = null;
      _pendingError = null;
    });
    if (media.kind == ChatMessageKind.audio) _audio.discardDraft();
    _uploader?.close();
    _uploader = null;
  }

  void _discardMedia() {
    if (_uploading || _sendingSelections) return;
    _selections.clear();
    setState(() {
      _pendingMedia = null;
      _pendingError = null;
    });
    _audio.discardDraft();
    _mediaError = null;
    _uploader?.close();
    _uploader = null;
  }

  void _confirmMedia(ChatMediaSelection media) {
    setState(() {
      _selections.remove(media);
      _pendingMedia = null;
      _pendingError = null;
      _uploadProgress = null;
      _uploading = false;
    });
    _uploader?.close();
    _uploader = null;
    if (media.kind == ChatMessageKind.audio) _audio.discardDraft();
  }

  Future<void> _sendPendingMedia() async {
    final media = _pendingMedia;
    if (media == null ||
        _uploading ||
        !_canSend ||
        _repo is! ChatOperationsRepository) {
      return;
    }
    final previouslyUncertain = media.sendUncertain;
    if (media.kind == ChatMessageKind.image &&
        _composer.state.draft.runes.length > 1000) {
      setState(() => _mediaError = context.l10n.imageCaptionsCanContainUp1000);
      return;
    }
    _uploadCancel = CancelToken();
    _uploadCancelled = false;
    setState(() {
      _uploading = true;
      _mediaError = null;
      _pendingError = null;
      _uploadProgress = null;
    });
    if (media.caption == null) {
      media.caption = _composer.state.draft;
      media.replyTo = _composer.state.replyTo?.id;
      // The pending bubble owns the caption/reply now; never restore them.
      if (media.kind == ChatMessageKind.image) _composer.edit('');
      _composer.setReply(null);
    }
    final caption = media.caption!;
    final reply = media.replyTo;
    try {
      _uploader ??=
          widget.mediaUploader ??
          MediaUploadService(
            allowedContentTypes: const {
              'image/jpeg',
              'image/png',
              'image/gif',
              'image/webp',
              'audio/mp4',
              'video/mp4',
              'video/quicktime',
              'video/webm',
            },
          );
      media.readyId ??= await _uploader!.upload(
        filename: media.filename,
        contentType: media.mime,
        bytes: media.bytes,
        isActive: () => mounted && _valid,
        cancelToken: _uploadCancel,
        onStage: (_) {
          if (mounted && _valid) setState(() => _uploadProgress = null);
        },
        onProgress: (sent, total) {
          if (mounted && _valid && total > 0) {
            setState(() => _uploadProgress = sent / total);
          }
        },
      );
      if (!mounted || !_valid) return;
      if (_uploadCancelled) {
        _dropCancelledMedia(media);
        return;
      }
      // Uploaded: the ring spins while the message is sent; no more cancel.
      setState(() => _uploadProgress = null);
      if (media.sendUncertain) {
        // The media may already be attached to a message. Reconcile before a
        // deliberate retry and reuse the same media ID (never upload another).
        await _refresh();
        if (!mounted || !_valid) return;
        final matches = _list.state.items.where(
          (m) => m.mediaId == media.readyId.toString(),
        );
        if (matches.isNotEmpty) {
          _confirmMedia(media);
          return;
        }
        if (!await _confirm(
          context.l10n.deliveryUnknown,
          context.l10n.historyCouldNotConfirmAttachmentSending,
          destructive: false,
        )) {
          if (mounted) setState(() => _pendingError = _uncertainLabel);
          return;
        }
        if (!mounted || !_valid) return;
      }
      media.sendUncertain = true;
      final message = await (_repo as ChatOperationsRepository).sendMedia(
        widget.conversation.id,
        kind: media.kind,
        mediaId: media.readyId!,
        durationMs: media.durationMs,
        caption:
            media.kind == ChatMessageKind.image && caption.trim().isNotEmpty
            ? caption
            : null,
        replyToId: reply,
      );
      if (!mounted || !_valid) return;
      _confirmMedia(media);
      await _receivedSentMessage(message);
    } catch (error) {
      if (_uploadCancelled) {
        if (mounted) _dropCancelledMedia(media);
        return;
      }
      if (!previouslyUncertain &&
          (error is ChatPreSendFailure ||
              error is ApiError &&
                  error.statusCode != null &&
                  error.statusCode! >= 400 &&
                  error.statusCode! < 500)) {
        media.sendUncertain = false;
      }
      if (mounted && _valid) {
        setState(
          () => _pendingError = media.sendUncertain ? _uncertainLabel : null,
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }
}
