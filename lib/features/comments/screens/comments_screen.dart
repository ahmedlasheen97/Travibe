import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'dart:async';
import 'package:travibe/features/chats/screens/chat_navigation.dart';
import 'package:travibe/features/chats/widgets/chat_emoji_picker.dart';
import 'package:travibe/features/chats/widgets/chat_send_button.dart';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/utils/formatters.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/features/comments/widgets/comment_row.dart';
import 'package:travibe/core/widgets/error_retry_view.dart';
import 'package:travibe/features/comments/cubit/comments_cubit.dart';
import 'package:travibe/features/comments/data/comment_model.dart';
import 'package:travibe/features/comments/data/comments_repo.dart';
import 'package:travibe/features/likes/cubit/likes_cubit.dart';
import 'package:travibe/core/utils/viewer_identity.dart';
import 'package:travibe/features/home/widgets/report_content_flow.dart';
import 'package:travibe/l10n/l10n.dart';

class CommentsScreen extends StatelessWidget {
  const CommentsScreen({
    super.key,
    this.parentId,
    this.commentsDisabled = false,
    this.highlightCommentId,
  });
  final int? parentId;
  final bool commentsDisabled;

  /// Scrolled into view and briefly tinted once loaded (notification deep link).
  final int? highlightCommentId;

  static Future<void> open(
    BuildContext context, {
    required int postId,
    int initialCount = 0,
    bool commentsDisabled = false,
    int? parentId,
    int? highlightCommentId,
    CommentsRepo? repo,
    LikesCubit? likes,
    void Function(int)? onCountChanged,
    void Function(ApiError)? onSyncError,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheetContext) => chatRouteScope(
        context,
        BlocProvider(
          create: (_) => CommentsCubit(
            postId: postId,
            initialCount: initialCount,
            repo: repo,
            likes: likes,
            onCountChanged: onCountChanged,
            onSyncError: onSyncError,
          )..load(parentId: parentId),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final keyboard = MediaQuery.viewInsetsOf(context).bottom;
              return AnimatedPadding(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(bottom: keyboard),
                child: SizedBox(
                  height: math.min(
                    614,
                    math.max(0, constraints.maxHeight - keyboard),
                  ),
                  // Own messenger so toasts (e.g. Report) show above the
                  // sheet instead of on the page beneath its barrier.
                  child: ScaffoldMessenger(
                    child: Scaffold(
                      backgroundColor: Colors.transparent,
                      resizeToAvoidBottomInset: false,
                      body: CommentsScreen(
                        parentId: parentId,
                        commentsDisabled: commentsDisabled,
                        highlightCommentId: highlightCommentId,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _CommentsView(
    parentId: parentId,
    commentsDisabled: commentsDisabled,
    highlightCommentId: highlightCommentId,
  );
}

/// The comment thread and composer without the sheet chrome, for the Post
/// screen. [header] scrolls above "Comments"; the composer stays pinned.
/// Needs a [CommentsCubit] above it.
class CommentsThreadView extends StatelessWidget {
  const CommentsThreadView({
    super.key,
    this.header,
    this.commentsDisabled = false,
    this.highlightCommentId,
    this.composerFocus,
  });
  final Widget? header;
  final bool commentsDisabled;
  final int? highlightCommentId;

  /// Lets the host focus "Add a comment" (e.g. from the post's comment icon).
  final FocusNode? composerFocus;

  @override
  Widget build(BuildContext context) => _CommentsView(
    commentsDisabled: commentsDisabled,
    highlightCommentId: highlightCommentId,
    embedded: true,
    header: header,
    focus: composerFocus,
  );
}

class _CommentsView extends StatefulWidget {
  const _CommentsView({
    this.parentId,
    required this.commentsDisabled,
    this.highlightCommentId,
    this.embedded = false,
    this.header,
    this.focus,
  });
  final int? parentId;
  final bool commentsDisabled;
  final int? highlightCommentId;
  final bool embedded;
  final Widget? header;
  final FocusNode? focus;
  @override
  State<_CommentsView> createState() => _CommentsViewState();
}

class _CommentsViewState extends State<_CommentsView>
    with WidgetsBindingObserver {
  final _text = TextEditingController();
  CommentModel? _editing;
  CommentModel? _replying;
  String? _mutationError;
  late final _ownFocus = widget.focus == null ? FocusNode() : null;
  FocusNode get _focus => widget.focus ?? _ownFocus!;
  final Set<int> _expanded = {};
  final _scroll = ScrollController();
  final _highlightKey = GlobalKey();
  bool _highlightScheduled = false, _highlighting = false;

  /// Lazily built rows: step down the list until the target row exists.
  Future<void> _revealHighlight() async {
    for (var step = 0; step < 20; step++) {
      if (!mounted) return;
      final target = _highlightKey.currentContext;
      if (target != null && target.mounted) {
        setState(() => _highlighting = true);
        await Scrollable.ensureVisible(
          target,
          alignment: 0.3,
          duration: const Duration(milliseconds: 250),
        );
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        if (mounted) setState(() => _highlighting = false);
        return;
      }
      if (!_scroll.hasClients ||
          _scroll.offset >= _scroll.position.maxScrollExtent) {
        return;
      }
      _scroll.jumpTo(
        (_scroll.offset + _scroll.position.viewportDimension * 0.8).clamp(
          0,
          _scroll.position.maxScrollExtent,
        ),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  int? get _parentId => _replying?.id ?? widget.parentId;

  /// The emoji picker replaces the keyboard, as in the chat composer.
  bool _emojiVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeMetrics() {
    // The picker waits until the native keyboard is gone.
    if (mounted && _emojiVisible) setState(() {});
  }

  void _toggleEmoji() {
    if (_emojiVisible) {
      _keyboard();
      return;
    }
    setState(() => _emojiVisible = true);
    _focus.requestFocus();
    SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
  }

  void _keyboard() {
    setState(() => _emojiVisible = false);
    _focus.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          !_emojiVisible &&
          _focus.hasFocus &&
          ModalRoute.isCurrentOf(context) != false) {
        SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      }
    });
  }

  void _insertEmoji(String emoji) {
    if (!mounted || context.read<CommentsCubit>().state.busy) return;
    _text.value = insertChatEmoji(_text.value, emoji);
  }

  bool get _showsPicker =>
      _emojiVisible && View.of(context).viewInsets.bottom == 0;

  /// Leaves room for the comments above it on small screens.
  double get _pickerHeight =>
      (MediaQuery.sizeOf(context).height * .3).clamp(90.0, 220.0);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _text.dispose();
    _ownFocus?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cubit = context.read<CommentsCubit>();
    final result = _editing == null
        ? await cubit.create(_text.text, parentId: _parentId)
        : await cubit.edit(_editing!, _text.text);
    if (!mounted) return;
    if (result.error != null) _error(result.error!);
    if (result.confirmed) {
      setState(() {
        _text.clear();
        _editing = null;
        _mutationError = null;
        _emojiVisible = false;
      });
    }
  }

  void _error(ApiError error) => setState(() => _mutationError = error.message);

  Future<void> _like(CommentModel comment) async {
    final error = await context.read<CommentsCubit>().toggleLike(comment);
    if (error != null && mounted) {
      TravibeToast.show(context, TravibeToastData.error(error.message));
    }
  }

  Future<void> _delete(CommentModel comment) async {
    final confirmed = await showGlassConfirmDialog(
      context,
      title: context.l10n.deleteComment,
      message: context.l10n.repliesMayAlsoAffectedDeletedReplies,
      confirmLabel: context.l10n.commonDelete,
    );
    if (!confirmed || !mounted) return;
    final cubit = context.read<CommentsCubit>();
    final result = await cubit.delete(comment);
    if (!mounted) return;
    if (result.error != null) {
      TravibeToast.show(context, TravibeToastData.error(result.error!.message));
    }
    if (result.confirmed) {
      if (_editing?.id == comment.id) {
        setState(() {
          _editing = null;
          _text.clear();
        });
      }
      // Restore controls remain in the sheet, above any keyboard or modal barrier.
      if (_replying?.id == comment.id) {
        setState(() {
          _replying = null;
          _text.clear();
        });
      }
    }
  }

  Future<void> _restore(int id, {CommentsCubit? cubit}) async {
    if (cubit == null && !mounted) return;
    final result = await (cubit ?? context.read<CommentsCubit>()).restore(id);
    if (mounted && result.error != null) _error(result.error!);
  }

  void _expand(CommentModel comment, {bool reply = false}) {
    final cubit = context.read<CommentsCubit>();
    cubit.remember(comment);
    setState(() {
      if (reply || !_expanded.contains(comment.id)) {
        _expanded.add(comment.id);
      } else {
        _expanded.remove(comment.id);
      }
      if (reply) {
        _replying = comment;
        _editing = null;
        _mutationError = null;
      }
    });
    if (_expanded.contains(comment.id) &&
        cubit.state.thread(comment.id).status == CommentsStatus.initial) {
      cubit.load(parentId: comment.id);
    }
    if (reply) _keyboard();
  }

  void _edit(CommentModel comment) {
    setState(() {
      _editing = comment;
      _replying = null;
      _mutationError = null;
      _text.text = comment.content ?? '';
    });
    _keyboard();
  }

  Widget _restoreControls(CommentsState state, int? parentId) => Wrap(
    children: [
      for (final comment in state.deleted.values.where(
        // Only its author may restore a comment.
        (c) => c.parentId == parentId && _isMine(c),
      ))
        TextButton(
          onPressed: state.busy ? null : () => _restore(comment.id),
          child: Text(
            context.l10n.restore(comment.content ?? context.l10n.commentNoun),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: commentTextStyle.copyWith(color: DarkColors.greyColor),
          ),
        ),
    ],
  );

  Widget _title(CommentsState state) => Row(
    children: [
      Text(
        widget.parentId == null ? context.l10n.comments : context.l10n.replies,
        style: commentTextStyle.copyWith(
          fontSize: 18,
          height: 24 / 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(width: 8),
      Text(
        formatCount(state.count),
        key: const ValueKey('comment-count'),
        style: commentTextStyle.copyWith(
          color: DarkColors.greyColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );

  Widget _embedded(CommentsState state) {
    final cubit = context.read<CommentsCubit>();
    return DefaultTextStyle(
      style: commentTextStyle,
      child: Column(
        children: [
          if (_syncSpinner(state)) _topSpinner(),
          Expanded(child: _thread(state)),
          if (state.syncError != null)
            _message(
              context.l10n.countRefreshFailed(state.syncError!.message),
              onRetry: state.busy || state.syncing ? null : cubit.synchronize,
            ),
          if (_mutationError != null)
            _message(
              _mutationError!,
              onDismiss: () => setState(() => _mutationError = null),
            ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: Color(0xFF0A0A0A),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: Color(0x66595959))),
            ),
            child: SafeArea(top: false, child: _composer(state)),
          ),
        ],
      ),
    );
  }

  /// Post header and "Comments" title, scrolled with the embedded thread.
  List<Widget> _embeddedHeader(CommentsState state) => [
    if (widget.header != null)
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        sliver: SliverToBoxAdapter(child: widget.header),
      ),
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      sliver: SliverToBoxAdapter(child: _title(state)),
    ),
  ];

  /// Typed text that hasn't been posted (or an edit that changed the text).
  bool get _hasDraft {
    final text = _text.text.trim();
    if (text.isEmpty) return false;
    final editing = _editing;
    return editing == null || text != (editing.content ?? '').trim();
  }

  bool _confirmingDiscard = false;
  double _draftDrag = 0;

  /// Back, swipe-down or the barrier with a draft asks before leaving the
  /// sheet (or the Post screen when embedded).
  Future<void> _confirmDiscard() async {
    if (_confirmingDiscard) return;
    _confirmingDiscard = true;
    try {
      final discard = await showGlassConfirmDialog(
        context,
        title: context.l10n.discardComment,
        message: context.l10n.commentWontPosted,
        confirmLabel: context.l10n.commonDiscard,
      );
      if (discard && mounted) {
        _text.clear();
        Navigator.of(context).pop();
      }
    } finally {
      _confirmingDiscard = false;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _text,
    builder: (context, child) {
      final draft = _hasDraft;
      return PopScope(
        canPop: !draft,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmDiscard();
        },
        // The sheet's own drag-to-close pops without asking PopScope, so a
        // downward drag outside the list is caught here while drafting.
        child: GestureDetector(
          onVerticalDragStart: draft && !widget.embedded
              ? (_) => _draftDrag = 0
              : null,
          onVerticalDragUpdate: draft && !widget.embedded
              ? (details) => _draftDrag += details.delta.dy
              : null,
          onVerticalDragEnd: draft && !widget.embedded
              ? (details) {
                  if (_draftDrag > 40 || (details.primaryVelocity ?? 0) > 300) {
                    _confirmDiscard();
                  }
                }
              : null,
          child: child,
        ),
      );
    },
    child: _content(),
  );

  Widget _content() => BlocBuilder<CommentsCubit, CommentsState>(
    builder: (context, state) {
      if (widget.embedded) return _embedded(state);
      final cubit = context.read<CommentsCubit>();
      return Material(
        color: const Color(0xFF0A0A0A),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: Color(0x66595959)),
        ),
        clipBehavior: Clip.antiAlias,
        child: DefaultTextStyle(
          style: commentTextStyle,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 32),
                  child: Container(
                    width: 112,
                    height: 4,
                    decoration: BoxDecoration(
                      color: DarkColors.whiteColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _title(state),
                ),
                const SizedBox(height: 24),
                if (state.syncError != null)
                  _message(
                    context.l10n.countRefreshFailed(state.syncError!.message),
                    onRetry: state.busy || state.syncing
                        ? null
                        : cubit.synchronize,
                  ),
                if (_syncSpinner(state)) _topSpinner(),
                Expanded(child: _thread(state)),
                if (_mutationError != null)
                  _message(
                    _mutationError!,
                    onDismiss: () => setState(() => _mutationError = null),
                  ),
                _composer(state),
              ],
            ),
          ),
        ),
      );
    },
  );

  /// Count sync stays silent once anything (comments or the first-load
  /// spinner) is on screen.
  bool _syncSpinner(CommentsState state) {
    final thread = state.thread(widget.parentId);
    // An empty refreshing thread already shows its own spinner.
    return state.syncing &&
        thread.status == CommentsStatus.loaded &&
        !thread.refreshing &&
        thread.comments.isEmpty;
  }

  Widget _topSpinner() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: Center(child: AppActivityIndicator(radius: 8)),
  );

  Widget _message(
    String message, {
    VoidCallback? onRetry,
    VoidCallback? onDismiss,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: commentTextStyle.copyWith(color: DarkColors.greyColor),
          ),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: Text(context.l10n.commonRetry)),
        if (onDismiss != null)
          IconButton(
            onPressed: onDismiss,
            tooltip: context.l10n.dismissError,
            icon: const Icon(Icons.close, size: 20, color: commentMutedColor),
          ),
      ],
    ),
  );

  Widget _composer(CommentsState state) {
    final unavailable =
        widget.commentsDisabled || state.deleted.containsKey(_parentId);
    final canWrite = !unavailable || _editing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.viewInsetsOf(context).bottom > 0
            ? 12
            : math.max(0, 34 - MediaQuery.paddingOf(context).bottom),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_editing != null || _replying != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _editing != null
                        ? context.l10n.editingComment
                        : context.l10n.replyingTo(
                            _replying!.user?.name ?? context.l10n.user,
                          ),
                    style: commentTextStyle.copyWith(
                      color: DarkColors.greyColor,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: state.busy
                      ? null
                      : () => setState(() {
                          _editing = null;
                          _replying = null;
                          _text.clear();
                          _mutationError = null;
                        }),
                  child: Text(context.l10n.commonCancel),
                ),
              ],
            ),
          if (!canWrite)
            Text(context.l10n.newCommentsUnavailable, style: commentTextStyle)
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(50),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        decoration: BoxDecoration(
                          color: const Color(0x801F1F1F),
                          border: Border.all(color: const Color(0x66595959)),
                          borderRadius: BorderRadius.circular(50),
                        ),
                        padding: const EdgeInsetsDirectional.only(
                          start: 8,
                          end: 16,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 36,
                              height: 44,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                tooltip: _emojiVisible
                                    ? context.l10n.showKeyboard
                                    : context.l10n.showEmojiPicker,
                                onPressed: state.busy ? null : _toggleEmoji,
                                icon: _emojiVisible
                                    ? const Icon(
                                        Icons.keyboard_outlined,
                                        size: 20,
                                        color: DarkColors.whiteColor,
                                      )
                                    : SvgPicture.asset(
                                        'assets/images/interactions/happyemoji.svg',
                                        width: 20,
                                        height: 20,
                                      ),
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _text,
                                focusNode: _focus,
                                enabled: !state.busy,
                                keyboardType: _emojiVisible
                                    ? TextInputType.none
                                    : TextInputType.multiline,
                                onTap: () {
                                  if (_emojiVisible) _keyboard();
                                },
                                minLines: 1,
                                maxLines: 4,
                                style: commentTextStyle.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                                cursorColor: DarkColors.whiteColor,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: InputDecoration(
                                  hintText: _editing != null
                                      ? context.l10n.editComment
                                      : _parentId == null
                                      ? context.l10n.addAComment
                                      : context.l10n.addAReply,
                                  hintStyle: commentTextStyle.copyWith(
                                    color: DarkColors.greyColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  filled: false,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Only there while there is something to send.
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _text,
                  builder: (context, value, _) => value.text.trim().isEmpty
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsetsDirectional.only(start: 8),
                          child: ChatSendButton(
                            icon: 'assets/images/home/send-2.svg',
                            tooltip: _editing == null
                                ? context.l10n.commonSend
                                : context.l10n.commonSave,
                            loading: state.busy,
                            onPressed: _submit,
                          ),
                        ),
                ),
              ],
            ),
          if (canWrite && _showsPicker)
            ChatEmojiPicker(height: _pickerHeight, onSelected: _insertEmoji),
        ],
      ),
    );
  }

  Widget _thread(CommentsState state) {
    final cubit = context.read<CommentsCubit>();
    final thread = state.thread(widget.parentId);
    final loading =
        thread.status == CommentsStatus.initial ||
        thread.status == CommentsStatus.loading;
    if (loading || thread.status == CommentsStatus.failure) {
      final status = loading
          ? const Center(child: CircularProgressIndicator())
          : ErrorRetryView(
              message: thread.error!.message,
              onRetry: () => cubit.load(parentId: widget.parentId),
            );
      if (!widget.embedded) return status;
      // The post stays visible while its comments load or fail.
      return CustomScrollView(
        slivers: [
          ..._embeddedHeader(state),
          SliverPadding(
            padding: const EdgeInsets.all(24),
            sliver: SliverToBoxAdapter(child: status),
          ),
        ],
      );
    }
    if (widget.highlightCommentId != null && !_highlightScheduled) {
      _highlightScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_revealHighlight()),
      );
    }
    return AppRefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          cubit.load(parentId: widget.parentId),
          for (final id in _expanded) cubit.load(parentId: id),
        ]);
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (event) {
          if (event.depth == 0 && event.metrics.extentAfter < 300) {
            cubit.more(parentId: widget.parentId);
          }
          return false;
        },
        child: CustomScrollView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (widget.embedded) ..._embeddedHeader(state),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.list(
                children: [
                  if (widget.parentId != null &&
                      state.known[widget.parentId] != null)
                    Text(
                      state.deleted.containsKey(widget.parentId)
                          ? context.l10n.commentDeleted
                          : state.known[widget.parentId]!.content ??
                                context.l10n.mediaComment,
                      style: commentTextStyle,
                    ),
                  if (thread.refreshing && thread.comments.isEmpty)
                    _topSpinner(),
                  if (thread.error != null)
                    ErrorRetryView(
                      message: thread.error!.message,
                      onRetry: () => cubit.load(parentId: widget.parentId),
                    ),
                  if (thread.comments.isEmpty)
                    Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text(context.l10n.noCommentsYet)),
                    ),
                  _restoreControls(state, widget.parentId),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.builder(
                itemCount: thread.comments.length,
                itemBuilder: (context, index) =>
                    _comment(thread.comments[index], state, 0),
              ),
            ),
            SliverToBoxAdapter(child: _pagination(thread, widget.parentId)),
          ],
        ),
      ),
    );
  }

  Widget _comment(CommentModel comment, CommentsState state, int depth) =>
      Padding(
        key: ValueKey('comment-${comment.id}'),
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (comment.id == widget.highlightCommentId)
              AnimatedContainer(
                key: _highlightKey,
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: _highlighting
                      ? DarkColors.primaryColor.withValues(alpha: 0.15)
                      : Colors.transparent,
                ),
                child: _commentRow(comment, state),
              )
            else
              _commentRow(comment, state),
            if (_expanded.contains(comment.id))
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: depth < 2 ? 40 : 0,
                  top: 12,
                ),
                child: _replies(comment.id, state, depth + 1),
              ),
          ],
        ),
      );

  Widget _commentRow(CommentModel comment, CommentsState state) => CommentRow(
    comment: comment,
    busy: state.busy || context.read<CommentsCubit>().isLikePending(comment.id),
    likePending: context.read<CommentsCubit>().isLikePending(comment.id),
    onLike: () => _like(comment),
    expanded: _expanded.contains(comment.id),
    onReply: widget.commentsDisabled || state.busy
        ? null
        : () => _expand(comment, reply: true),
    onToggleReplies: () => _expand(comment),
    onEdit: () => _edit(comment),
    onDelete: () => _delete(comment),
    onReport: _canReport(comment) ? () => _report(comment) : null,
  );

  /// Without both ids, `can_edit` (author only) stands in for ownership.
  bool _isMine(CommentModel comment) {
    final author = normalizeUserId(comment.user?.id);
    final viewer = viewerUserId(context);
    return author != null && viewer != null
        ? author == viewer
        : comment.permissions.canEdit;
  }

  /// Others' comments only.
  bool _canReport(CommentModel comment) =>
      comment.deletedAt == null &&
      normalizeUserId(comment.user?.id) != null &&
      !_isMine(comment);

  Future<void> _report(CommentModel comment) => reportContentFlow(
    context,
    noun: 'comment',
    send: (submission) => context.read<CommentsCubit>().report(
      comment,
      submission.reason,
      description: submission.description,
    ),
  );

  Widget _replies(int parentId, CommentsState state, int depth) {
    final thread = state.thread(parentId);
    final cubit = context.read<CommentsCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (thread.status == CommentsStatus.initial ||
            thread.status == CommentsStatus.loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (thread.status == CommentsStatus.failure)
          ErrorRetryView(
            message: thread.error!.message,
            onRetry: () => cubit.load(parentId: parentId),
          )
        else ...[
          if (thread.refreshing && thread.comments.isEmpty) _topSpinner(),
          if (thread.error != null)
            ErrorRetryView(
              message: thread.error!.message,
              onRetry: () => cubit.load(parentId: parentId),
            ),
          if (thread.comments.isEmpty)
            Text(context.l10n.noRepliesYet, style: commentTextStyle),
          for (final comment in thread.comments)
            _comment(comment, state, depth),
          _pagination(thread, parentId),
        ],
        _restoreControls(state, parentId),
      ],
    );
  }

  Widget _pagination(CommentThreadState thread, int? parentId) {
    final cubit = context.read<CommentsCubit>();
    if (thread.loadingMore) {
      return const Center(child: CircularProgressIndicator());
    }
    if (thread.paginationError != null) {
      return ErrorRetryView(
        message: thread.paginationError!.message,
        onRetry: () => cubit.more(parentId: parentId, retry: true),
      );
    }
    return thread.hasMore
        ? TextButton(
            onPressed: () => cubit.more(parentId: parentId),
            child: Text(
              parentId == null
                  ? context.l10n.commonLoadMore
                  : context.l10n.loadMoreReplies,
            ),
          )
        : const SizedBox.shrink();
  }
}
