import 'package:travibe/core/theme/app_font.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/l10n/l10n.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/models/public_user_model.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/core/widgets/sheet_handle.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/home/widgets/home_user_avatar.dart';
import 'package:travibe/features/shares/cubit/send_post_cubit.dart';
import 'package:travibe/features/shares/data/post_share_actions.dart';
import 'package:travibe/features/shares/data/send_post_repo.dart';
import 'package:travibe/features/shares/data/share_post_messenger.dart';
import 'package:travibe/core/widgets/options_sheet.dart';

const _text = TextStyle(
  fontFamily: 'Plus Jakarta Sans',
  fontFamilyFallback: appFontFallback,
  fontSize: 14,
  color: DarkColors.whiteColor,
  decoration: TextDecoration.none,
  height: 1.5,
);
const _divider = Color(0xFF262626);
const _gutter = 20.0;

class SendPostSheet extends StatefulWidget {
  const SendPostSheet({
    super.key,
    required this.post,
    this.repo,
    this.messenger,
    this.actions,
  });
  final PostModel post;
  final SendPostRepo? repo;
  final SharePostMessenger? messenger;
  final PostShareActions? actions;

  static String fallbackText(PostModel post) =>
      post.content?.trim().isNotEmpty == true
      ? post.content!
      : L10n.current.postOnTravibe;

  /// Only public posts can be sent; others show a SnackBar instead.
  static Future<void> show(
    BuildContext context, {
    required PostModel post,
    SendPostRepo? repo,
    SharePostMessenger? messenger,
    PostShareActions? actions,
  }) async {
    final id = int.tryParse(post.id);
    if (id == null || id < 1 || post.visibility != 'public') {
      TravibeToast.show(
        context,
        TravibeToastData.info(context.l10n.onlyPublicPostsCanShared),
      );
      return;
    }
    await showOptionsSheet<void>(
      context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SendPostSheet(
        post: post,
        repo: repo,
        messenger: messenger,
        actions: actions,
      ),
    );
  }

  @override
  State<SendPostSheet> createState() => _SendPostSheetState();
}

class _SendPostSheetState extends State<SendPostSheet> {
  late final SendPostCubit _people;
  late final PostShareActions _actions;
  final _message = TextEditingController();

  /// The external action in flight: true = Copy Link, false = More Options.
  bool? _busyCopy;
  bool get _busy => _busyCopy != null;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _actions =
        widget.actions ??
        PostShareActions(
          verifiedPostUri: widget.post.shareUri,
          text: SendPostSheet.fallbackText(widget.post),
        );
    _people = SendPostCubit(
      post: widget.post,
      repo: widget.repo,
      messenger: widget.messenger,
    )..load();
  }

  @override
  void dispose() {
    _people.close();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final toast = TravibeToast.of(context);
    final navigator = Navigator.of(context);
    final sent = await _people.send(_message.text);
    if (!mounted || sent == null || sent.isEmpty) return;
    final label = _sentLabel(sent, _people.noteFailed);
    if (_people.state.selected.isNotEmpty) {
      // Partial failure: keep the sheet open so failed people can be retried.
      toast.present(TravibeToastData.info(label));
      return;
    }
    navigator.pop();
    toast.present(TravibeToastData.info(label));
  }

  static String _sentLabel(
    List<PublicUserModel> sent,
    List<PublicUserModel> noteFailed,
  ) {
    final label = sent.length == 1
        ? L10n.current.sentTo(sent.single.name)
        : L10n.current.sentToPeople(sent.length);
    if (noteFailed.isEmpty) return label;
    final who = noteFailed.length == 1
        ? noteFailed.single.name
        : L10n.current.peopleCount(noteFailed.length);
    return L10n.current.messageDidntSend(label, who);
  }

  Future<void> _external({
    required bool copy,
    required BuildContext anchor,
  }) async {
    if (_busy) return;
    if (copy ? !_actions.available : !_actions.canShare) return;
    setState(() {
      _busyCopy = copy;
      _feedback = null;
    });
    try {
      if (copy) {
        await _actions.copyLink();
      } else {
        final box = anchor.findRenderObject() as RenderBox;
        final origin = box.localToGlobal(Offset.zero) & box.size;
        await _actions.moreOptions(origin);
      }
      if (mounted && copy) setState(() => _feedback = context.l10n.linkCopied);
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint(
          'SendPostSheet ${copy ? L10n.current.copyLinkTitle : L10n.current.moreOptions2} failed '
          'on ${defaultTargetPlatform.name}; '
          'operation=${copy ? 'Clipboard.setData' : 'travibe/post_sharing.share'}: $error',
        );
        debugPrintStack(stackTrace: stackTrace);
      }
      if (mounted) {
        setState(
          () => _feedback = copy
              ? context.l10n.unableCopyLinkTryAgain
              : context.l10n.unableOpenSharingOptionsTryAgain,
        );
      }
    } finally {
      if (mounted) setState(() => _busyCopy = null);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 12, bottom: 20),
        child: BlocBuilder<SendPostCubit, SendPostState>(
          bloc: _people,
          builder: (context, state) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: SheetHandle()),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _gutter),
                child: Text(
                  context.l10n.sendPost,
                  key: const ValueKey('send-post-title'),
                  style: _text.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _gutter),
                child: _search(),
              ),
              const SizedBox(height: 16),
              const Divider(color: _divider, height: 1),
              const SizedBox(height: 14),
              _peopleSection(state),
              const SizedBox(height: 14),
              const Divider(color: _divider, height: 1),
              const SizedBox(height: 14),
              if (state.selected.isEmpty)
                ..._externalActions()
              else
                ..._compose(state),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _search() => TextField(
    key: const ValueKey('send-post-search'),
    onChanged: _people.search,
    style: _text,
    cursorColor: DarkColors.whiteColor,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: context.l10n.commonSearch,
      hintStyle: _text.copyWith(color: DarkColors.greyColor),
      prefixIcon: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: SvgPicture.asset(
          'assets/images/interactions/search-normal.svg',
          key: const ValueKey('send-post-search-icon'),
          width: 20,
          height: 20,
        ),
      ),
      filled: true,
      fillColor: const Color(0xFF141414),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: _divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: DarkColors.greyColor),
      ),
    ),
  );

  Widget _peopleSection(SendPostState state) {
    final users = state.visibleUsers;
    final status = !state.validQuery
        ? Text(context.l10n.searchMustContain3100Characters, style: _text)
        : state.loading && users.isEmpty
        ? SizedBox(
            height: 96,
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: context.l10n.loadingPeople,
              ),
            ),
          )
        : users.isEmpty && state.error == null
        ? Text(
            state.query.isEmpty
                ? context.l10n.noSuggestedPeopleYet
                : context.l10n.noPeopleFound,
            style: _text,
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (status != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _gutter),
            child: status,
          )
        else if (users.isNotEmpty)
          SizedBox(
            // Avatar + gap + two name lines, growing with the text scale.
            height:
                64 + MediaQuery.textScalerOf(context).scale(12 * 1.3 * 2) + 6,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: _gutter),
              itemCount: users.length + (state.hasMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                if (index == users.length) {
                  return Center(
                    child: TextButton(
                      onPressed: state.loadingMore ? null : _people.more,
                      child: Text(
                        state.loadingMore
                            ? context.l10n.commonLoading2
                            : context.l10n.morePeople,
                        style: _text,
                      ),
                    ),
                  );
                }
                final user = users[index];
                return _person(
                  user,
                  selected: state.isSelected(user.id),
                  enabled: !state.sending,
                );
              },
            ),
          ),
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _gutter),
            child: Column(
              children: [
                Text(state.error!, style: _text, textAlign: TextAlign.center),
                TextButton(
                  onPressed: state.loadingMore
                      ? null
                      : state.hasMore
                      ? _people.more
                      : _people.load,
                  child: Text(context.l10n.retryPeople, style: _text),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _person(
    PublicUserModel user, {
    required bool selected,
    required bool enabled,
  }) {
    final onTap = enabled ? () => _people.toggle(user) : null;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: user.name,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('send-post-user-${user.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 72,
          child: Column(
            children: [
              SizedBox.square(
                dimension: 52,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    HomeUserAvatar(url: user.avatarUrl, size: 52),
                    if (selected)
                      PositionedDirectional(
                        key: ValueKey('send-post-selected-${user.id}'),
                        end: -2,
                        bottom: -2,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: DarkColors.primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: DarkColors.backgroundColor,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.check,
                            size: 11,
                            color: DarkColors.whiteColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                user.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: _text.copyWith(fontSize: 12, height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _externalActions() => [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: _gutter - 8),
      child: Row(
        children: [
          Builder(
            builder: (anchor) => _action(
              context.l10n.copyLinkTitle,
              _busyCopy == true
                  ? _actionSpinner
                  : SvgPicture.asset(
                      'assets/images/interactions/link.svg',
                      width: 46,
                      height: 46,
                    ),
              _busy ? null : () => _external(copy: true, anchor: anchor),
            ),
          ),
          Builder(
            builder: (anchor) => _action(
              context.l10n.moreOptions2,
              _busyCopy == false
                  ? _actionSpinner
                  : SvgPicture.asset(
                      'assets/images/interactions/share.svg',
                      width: 32,
                      height: 32,
                    ),
              _busy || !_actions.canShare
                  ? null
                  : () => _external(copy: false, anchor: anchor),
            ),
          ),
        ],
      ),
    ),
    if (_feedback != null) ...[
      const SizedBox(height: 8),
      Semantics(
        liveRegion: true,
        child: Text(_feedback!, style: _text, textAlign: TextAlign.center),
      ),
    ],
  ];

  List<Widget> _compose(SendPostState state) => [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: _gutter),
      child: TextField(
        key: const ValueKey('send-post-message'),
        controller: _message,
        enabled: !state.sending,
        style: _text,
        cursorColor: DarkColors.whiteColor,
        minLines: 1,
        maxLines: 4,
        maxLength: 1000,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        // The global InputDecorationTheme fills fields white with an outline;
        // every fill/border slot is overridden so the field is transparent.
        decoration: InputDecoration(
          hintText: context.l10n.writeMessage,
          hintStyle: _text.copyWith(color: DarkColors.greyColor),
          filled: false,
          fillColor: Colors.transparent,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          counterText: '',
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    ),
    if (state.failures.isNotEmpty) ...[
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: _gutter),
        child: Semantics(
          liveRegion: true,
          child: Column(
            key: const ValueKey('send-post-failures'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final user in state.selected)
                if (state.failures[user.id] case final message?)
                  Text(
                    '${user.name}: $message',
                    style: _text.copyWith(
                      fontSize: 12,
                      color: DarkColors.primaryColor,
                    ),
                  ),
            ],
          ),
        ),
      ),
    ],
    const SizedBox(height: 48),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: _gutter),
      child: CustomButton(
        key: const ValueKey('send-post-send'),
        title: state.sending
            ? context.l10n.commonSending
            : context.l10n.commonSend,
        onPressed: state.sending ? null : _send,
      ),
    ),
  ];

  Widget get _actionSpinner => Semantics(
    label: context.l10n.openingShareAction,
    child: const AppActivityIndicator(),
  );

  Widget _action(String label, Widget icon, VoidCallback? onPressed) =>
      SizedBox(
        width: 96,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: DarkColors.whiteColor,
            disabledForegroundColor: DarkColors.greyColor,
          ),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: DarkColors.darkgreyColor,
                  shape: BoxShape.circle,
                ),
                child: Center(child: icon),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: _text.copyWith(
                  fontSize: 12,
                  color: onPressed == null
                      ? DarkColors.greyColor
                      : DarkColors.whiteColor,
                ),
              ),
            ],
          ),
        ),
      );
}
