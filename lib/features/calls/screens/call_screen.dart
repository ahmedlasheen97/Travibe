import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/theme/app_font.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/constants/feature_flags.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/core/widgets/glass_surface.dart';
import 'package:travibe/features/home/widgets/home_user_avatar.dart';
import '../cubit/call_cubit.dart';
import '../data/call_models.dart';
import '../widgets/call_timer.dart';
import 'package:travibe/l10n/l10n.dart';

const _icons = 'assets/images/icons';
const _secondary = Color(0xFFBDBCBB);
const _brandText = Color(0xFFFD793C);

TextStyle _style(
  double size,
  FontWeight weight, [
  Color color = Colors.white,
]) => TextStyle(
  fontFamily: 'Plus Jakarta Sans',
  fontFamilyFallback: appFontFallback,
  color: color,
  fontSize: AppSizes.adaptiveFont(size),
  fontWeight: weight,
  height: 24 / size,
);

/// Every state of a voice call. Leaving it keeps the call going.
class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.onAccept,
    this.showRating = kEnableCallRating,
    this.onRated,
    this.closeAfter = const Duration(seconds: 3),
  });
  final VoidCallback onAccept;

  /// "How was the call quality?" after a completed call.
  final bool showRating;

  /// Completes with false when the answer was not saved: the question returns.
  final Future<bool> Function(String callId, {required bool good})? onRated;

  /// Results without anything to do close by themselves.
  final Duration closeAfter;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  Timer? _close;

  /// The call whose question was answered.
  String? _rated;

  @override
  void initState() {
    super.initState();
    _schedule(context.read<CallCubit>().state);
  }

  void _schedule(CallState state) {
    _close?.cancel();
    _close = null;
    if (state is! CallEnded || state.canRetry || _isSummary(state)) return;
    final cubit = context.read<CallCubit>();
    _close = Timer(widget.closeAfter, cubit.dismiss);
  }

  Future<void> _rate(String callId, bool good) async {
    if (_rated == callId) return;
    setState(() => _rated = callId);
    final saved = await widget.onRated?.call(callId, good: good) ?? true;
    if (!saved && mounted && _rated == callId) setState(() => _rated = null);
  }

  static bool _isSummary(CallEnded state) =>
      state.outcome == CallOutcome.completed && state.duration != null;

  @override
  void dispose() {
    _close?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: DarkColors.backgroundColor,
    body: SafeArea(
      child: BlocConsumer<CallCubit, CallState>(
        listener: (_, state) => _schedule(state),
        // Keep the last frame while the closing animation runs.
        buildWhen: (_, state) => state is! CallIdle,
        builder: (context, state) => switch (state) {
          CallIdle() => const SizedBox.shrink(),
          final CallLive live => _live(context, live),
          final CallEnded ended => _ended(context, ended),
        },
      ),
    ),
  );

  Widget _layout({
    required Widget leading,
    required String title,
    required CallPerson peer,
    required Widget status,
    bool rings = true,
    List<Widget> below = const [],
    Widget? bottom,
  }) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: IntrinsicHeight(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.adaptiveWidth(20),
            ),
            child: Column(
              children: [
                SizedBox(height: AppSizes.adaptiveHeight(20)),
                Row(
                  children: [
                    leading,
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: _style(18, FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: BackButtonWidget.size),
                  ],
                ),
                SizedBox(height: AppSizes.adaptiveHeight(38)),
                _CallAvatar(url: peer.avatarUrl, rings: rings),
                SizedBox(height: AppSizes.adaptiveHeight(rings ? 24 : 4)),
                Text(
                  peer.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: _style(18, FontWeight.w600),
                ),
                SizedBox(height: AppSizes.adaptiveHeight(4)),
                Semantics(liveRegion: true, child: status),
                ...below,
                const Spacer(),
                if (bottom != null) ...[
                  SizedBox(height: AppSizes.adaptiveHeight(24)),
                  bottom,
                ],
                SizedBox(height: AppSizes.adaptiveHeight(24)),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _text(String value, [Color color = _secondary]) => Text(
    value,
    textAlign: TextAlign.center,
    style: _style(14, FontWeight.w400, color),
  );

  Widget _live(BuildContext context, CallLive state) {
    final cubit = context.read<CallCubit>();
    final incoming = state.phase == CallPhase.incoming;
    return _layout(
      leading: _GlassIconButton(
        tooltip: context.l10n.minimizeCall,
        asset: '$_icons/call_arrow_down.svg',
        onTap: () => Navigator.of(context).maybePop(),
      ),
      title: incoming ? context.l10n.incomingVoiceCall : context.l10n.voiceCall,
      peer: state.peer,
      status: switch (state) {
        CallLive(reconnecting: true) => _text(context.l10n.reconnecting),
        CallLive(phase: CallPhase.active, :final connectedAt?) => CallTimer(
          since: connectedAt,
          builder: (_, elapsed) => _text(elapsed, _brandText),
        ),
        CallLive(phase: CallPhase.incoming) => _text(context.l10n.isCallingYou),
        CallLive(phase: CallPhase.starting || CallPhase.outgoing) => _text(
          context.l10n.calling,
        ),
        _ => _text(context.l10n.connecting),
      },
      bottom: incoming
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _RoundAction(
                  label: context.l10n.commonDecline,
                  asset: '$_icons/call_slash.svg',
                  color: DarkColors.dangerColor,
                  large: true,
                  onTap: () => unawaited(cubit.hangUp()),
                ),
                SizedBox(width: AppSizes.adaptiveWidth(112)),
                _RoundAction(
                  label: context.l10n.commonAccept,
                  asset: '$_icons/call_outline.svg',
                  color: const Color(0xFF22C55E),
                  large: true,
                  onTap: widget.onAccept,
                ),
              ],
            )
          : _Panel(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RoundAction(
                    label: context.l10n.mute,
                    asset: '$_icons/call_mic_slash.svg',
                    selected: state.muted,
                    onTap: () => unawaited(cubit.toggleMute()),
                  ),
                  SizedBox(width: AppSizes.adaptiveWidth(48)),
                  _RoundAction(
                    label: context.l10n.speaker,
                    asset: '$_icons/call_volume_high.svg',
                    selected: state.speaker,
                    onTap: () => unawaited(cubit.toggleSpeaker()),
                  ),
                  SizedBox(width: AppSizes.adaptiveWidth(48)),
                  _RoundAction(
                    label: context.l10n.end,
                    asset: '$_icons/call_slash.svg',
                    color: DarkColors.dangerColor,
                    onTap: () => unawaited(cubit.hangUp()),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _ended(BuildContext context, CallEnded state) {
    final cubit = context.read<CallCubit>();
    final summary = _isSummary(state);
    final id = state.callId;
    return _layout(
      leading: BackButtonWidget(onTap: cubit.dismiss),
      title: context.l10n.voiceCall,
      peer: state.peer,
      rings: !summary,
      status: _text(switch (state.outcome) {
        CallOutcome.completed => context.l10n.callEnded,
        CallOutcome.declined => context.l10n.callDeclined,
        CallOutcome.noAnswer => context.l10n.noAnswer,
        CallOutcome.missed => context.l10n.missedCall,
        CallOutcome.busy => context.l10n.lineBusyTryAgainLater,
        CallOutcome.answeredElsewhere => context.l10n.answeredOnAnotherDevice,
        CallOutcome.failed => state.message ?? context.l10n.callFailed,
      }),
      below: [
        if (summary) ...[
          SizedBox(height: AppSizes.adaptiveHeight(24)),
          Text(
            formatCallDuration(state.duration!),
            style: _style(32, FontWeight.w700).copyWith(height: 1),
          ),
          SizedBox(height: AppSizes.adaptiveHeight(8)),
          Text(
            context.l10n.voiceCallToday(
              MaterialLocalizations.of(
                context,
              ).formatTimeOfDay(TimeOfDay.fromDateTime(state.at.toLocal())),
            ),
            textAlign: TextAlign.center,
            style: _style(14, FontWeight.w500, _secondary),
          ),
          if (widget.showRating && id != null) ...[
            SizedBox(height: AppSizes.adaptiveHeight(32)),
            _Rating(
              done: _rated == id,
              onRated: (good) => unawaited(_rate(id, good)),
            ),
          ],
        ],
      ],
      bottom: state.canRetry
          ? CustomButton(
              key: const ValueKey('call-retry'),
              title: context.l10n.tryAgainAction,
              onPressed: () => unawaited(cubit.retry()),
            )
          : null,
    );
  }
}

class _CallAvatar extends StatelessWidget {
  const _CallAvatar({required this.url, required this.rings});
  final String? url;
  final bool rings;

  @override
  Widget build(BuildContext context) {
    double size(double value) => AppSizes.adaptiveWidth(value);
    Widget ring(String name, double value) => SvgPicture.asset(
      '$_icons/$name.svg',
      width: size(value),
      height: size(value),
      excludeFromSemantics: true,
    );
    return SizedBox.square(
      dimension: size(160),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (rings) ring('call_ring_outer', 160),
          if (rings) ring('call_ring_inner', 140),
          HomeUserAvatar(url: url, size: size(120)),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.tooltip,
    required this.asset,
    required this.onTap,
  });
  final String tooltip, asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    iconSize: BackButtonWidget.size,
    style: IconButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(BackButtonWidget.size),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const CircleBorder(),
    ),
    onPressed: onTap,
    icon: GlassSurface(
      radius: 999,
      opacity: .65,
      child: SizedBox.square(
        dimension: BackButtonWidget.size,
        child: Center(
          child: SvgPicture.asset(
            asset,
            width: BackButtonWidget.iconSize,
            height: BackButtonWidget.iconSize,
          ),
        ),
      ),
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: AppSizes.adaptiveWidth(32),
      vertical: AppSizes.adaptiveHeight(16),
    ),
    decoration: BoxDecoration(
      color: const Color(0xFF171717),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFF2F2E2D)),
    ),
    // Large text must not push End off the panel.
    child: FittedBox(fit: BoxFit.scaleDown, child: child),
  );
}

/// A labelled round button. With [selected] it is a switch: dark when off,
/// white when on.
class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.label,
    required this.asset,
    required this.onTap,
    this.color,
    this.selected,
    this.large = false,
  });
  final String label, asset;
  final VoidCallback onTap;
  final Color? color;
  final bool? selected;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final on = selected == true;
    final icon = AppSizes.adaptiveWidth(large ? 32 : 24);
    return MergeSemantics(
      child: Semantics(
        button: true,
        toggled: selected,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              key: ValueKey('call-${label.toLowerCase()}'),
              color: color ?? (on ? Colors.white : const Color(0x801F1F1F)),
              shape: const CircleBorder(
                side: BorderSide(color: Color(0x66595959)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.all(
                    AppSizes.adaptiveWidth(large ? 24 : 12),
                  ),
                  child: SvgPicture.asset(
                    asset,
                    width: icon,
                    height: icon,
                    excludeFromSemantics: true,
                    colorFilter: ColorFilter.mode(
                      on ? Colors.black : Colors.white,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: AppSizes.adaptiveHeight(8)),
            Text(
              label,
              style: _style(16, large ? FontWeight.w600 : FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating({required this.done, required this.onRated});
  final bool done;
  final ValueChanged<bool> onRated;

  @override
  Widget build(BuildContext context) => _Panel(
    child: done
        ? Text(
            context.l10n.thanksFeedback,
            style: _style(16, FontWeight.w500, _secondary),
          )
        : Column(
            key: const ValueKey('call-rating'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.howCallQuality,
                style: _style(16, FontWeight.w500, _secondary),
              ),
              SizedBox(height: AppSizes.adaptiveHeight(16)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _GlassIconButton(
                    tooltip: context.l10n.good,
                    asset: '$_icons/call_like.svg',
                    onTap: () => onRated(true),
                  ),
                  SizedBox(width: AppSizes.adaptiveWidth(16)),
                  _GlassIconButton(
                    tooltip: context.l10n.bad,
                    asset: '$_icons/call_dislike.svg',
                    onTap: () => onRated(false),
                  ),
                ],
              ),
            ],
          ),
  );
}
