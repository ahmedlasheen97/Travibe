import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/theme/app_font.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/features/chats/data/chat_models.dart';
import '../cubit/call_cubit.dart';
import '../data/call_models.dart';
import 'call_host.dart';
import 'package:travibe/l10n/l10n.dart';

const _icons = 'assets/images/icons';
const _grey = Color(0xFF989693);

String _time(BuildContext context, DateTime value) => MaterialLocalizations.of(
  context,
).formatTimeOfDay(TimeOfDay.fromDateTime(value.toLocal()));

/// Phone button of the chat header: hidden when the server allows no call,
/// dimmed during a call.
class ChatCallButton extends StatelessWidget {
  const ChatCallButton({super.key, required this.conversation});
  final ChatConversation conversation;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<CallCubit?>();
    final host = CallScope.maybeOf(context);
    if (cubit == null ||
        host == null ||
        !conversation.canCall ||
        conversation.isBlocked == true ||
        cubit.isUnavailable(conversation.id)) {
      return const SizedBox.shrink();
    }
    final live = cubit.live;
    final peer = conversation.participant;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: IconButton(
        key: const ValueKey('chat-call-button'),
        tooltip: context.l10n.voiceCallTooltip,
        style: IconButton.styleFrom(
          minimumSize: const Size.square(44),
          maximumSize: const Size.square(44),
          backgroundColor: const Color(0xFF151515),
          disabledBackgroundColor: const Color(0xFF201F1F),
          side: BorderSide(color: live ? Colors.transparent : Colors.white12),
          shape: const CircleBorder(),
        ),
        // Figma's disabled button has the filled handset, not a faded outline.
        icon: SvgPicture.asset(
          '$_icons/${live ? 'call_filled' : 'call_outline'}.svg',
          width: 24,
          height: 24,
          colorFilter: live
              ? const ColorFilter.mode(Color(0xFF2F2E2D), BlendMode.srcIn)
              : null,
        ),
        onPressed: live
            ? null
            : () => unawaited(
                host.start(
                  CallPerson(
                    id: peer.id,
                    name: peer.name,
                    avatarUrl: peer.avatarUrl,
                  ),
                  conversation.id,
                ),
              ),
      ),
    );
  }
}

/// The live call of [conversationId], for its card in the chat.
CallLive? watchLiveCall(BuildContext context, String conversationId) {
  final state = context.watch<CallCubit?>()?.state;
  return state is CallLive && state.conversationId == conversationId
      ? state
      : null;
}

/// The call in progress, at the end of the chat. The server only adds a
/// message once the call is over.
class ChatLiveCallCard extends StatelessWidget {
  const ChatLiveCallCard({super.key, required this.call});
  final CallLive call;

  @override
  Widget build(BuildContext context) {
    final time = _time(context, call.since);
    return _CallCard(
      key: const ValueKey('chat-live-call'),
      outgoing: call.outgoing,
      icon: 'call_filled',
      // Figma: brighter for the caller, darker for the person being called.
      iconColor: call.outgoing
          ? const Color(0xFFE45C10)
          : const Color(0xFFB6450A),
      iconBackground: const Color(0xFF491601),
      title: call.phase == CallPhase.incoming
          ? context.l10n.callingYou
          : context.l10n.audioCall,
      subtitle: call.outgoing && call.ringing
          ? time
          : context.l10n.startedAt(time),
      onOpen: () => unawaited(CallScope.maybeOf(context)?.resume()),
    );
  }
}

/// A finished call. One message draws both of Figma's cards for an answered
/// call; the start is the message time minus the talk time.
class ChatCallMessage extends StatelessWidget {
  const ChatCallMessage({
    super.key,
    required this.call,
    required this.at,
    required this.outgoing,
  });
  final CallSummary? call;
  final DateTime? at;
  final bool outgoing;

  @override
  Widget build(BuildContext context) {
    final call = this.call, at = this.at;
    final title = call?.title(outgoing: outgoing) ?? context.l10n.audioCall;
    final ended = at == null ? null : _time(context, at);
    if (call == null || !call.completed) {
      final missed = call?.missed(outgoing: outgoing) ?? false;
      return _CallCard(
        outgoing: outgoing,
        icon: missed ? 'call_received' : 'call_slash',
        iconColor: missed ? null : _grey,
        iconBackground: missed
            ? const Color(0xFF490B06)
            : const Color(0xFF0E0D0D),
        title: title,
        titleColor: missed ? DarkColors.dangerColor : Colors.white,
        subtitle: ended == null ? null : context.l10n.at(ended),
      );
    }
    final duration = Duration(seconds: call.durationSeconds ?? 0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      crossAxisAlignment: outgoing
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        if (call.durationSeconds != null && at != null) ...[
          _CallCard(
            outgoing: outgoing,
            icon: 'call_filled',
            iconColor: _grey,
            title: title,
            subtitle: context.l10n.startedAt(
              _time(context, at.subtract(duration)),
            ),
          ),
          const SizedBox(height: 16),
        ],
        _CallCard(
          outgoing: outgoing,
          icon: 'call_slash',
          iconColor: _grey,
          title: title,
          subtitle: ended == null ? null : context.l10n.endedAt(ended),
        ),
      ],
    );
  }
}

class _CallCard extends StatelessWidget {
  const _CallCard({
    super.key,
    required this.outgoing,
    required this.icon,
    required this.title,
    this.subtitle,
    this.titleColor = Colors.white,
    this.iconColor,
    this.iconBackground = const Color(0xFF0E0D0D),
    this.onOpen,
  });
  final bool outgoing;
  final String icon, title;
  final String? subtitle;
  final Color titleColor, iconBackground;

  /// Null keeps the icon's own colour.
  final Color? iconColor;
  final VoidCallback? onOpen;

  TextStyle _style(FontWeight weight, Color color) => TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontFamilyFallback: appFontFallback,
    color: color,
    fontSize: AppSizes.adaptiveFont(16),
    fontWeight: weight,
    height: 1.5,
  );

  @override
  Widget build(BuildContext context) {
    const corner = Radius.circular(16);
    return Container(
      width: AppSizes.adaptiveWidth(225),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF171717),
        borderRadius: BorderRadius.only(
          topLeft: outgoing ? corner : Radius.zero,
          topRight: outgoing ? Radius.zero : corner,
          bottomLeft: corner,
          bottomRight: corner,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: iconBackground,
                ),
                child: SvgPicture.asset(
                  '$_icons/$icon.svg',
                  width: 24,
                  height: 24,
                  excludeFromSemantics: true,
                  colorFilter: iconColor == null
                      ? null
                      : ColorFilter.mode(iconColor!, BlendMode.srcIn),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: _style(FontWeight.w600, titleColor)),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: _style(FontWeight.w400, const Color(0xFFBDBCBB)),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (onOpen != null) ...[
            const SizedBox(height: 10),
            Material(
              color: const Color(0xFF2F2E2D),
              borderRadius: BorderRadius.circular(32),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onOpen,
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    context.l10n.openAction,
                    style: _style(FontWeight.w500, Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
