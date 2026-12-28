import 'package:flutter/material.dart';
import 'package:travibe/core/utils/text_direction.dart';
import 'package:travibe/l10n/l10n.dart';

/// Layout-measured preview, with original Unicode text retained for selection.
class ChatExpandableText extends StatefulWidget {
  const ChatExpandableText({
    super.key,
    required this.text,
    required this.messageId,
  });
  final String text, messageId;
  @override
  State<ChatExpandableText> createState() => _ChatExpandableTextState();
}

class _ChatExpandableTextState extends State<ChatExpandableText> {
  static const _style = TextStyle(
    color: Colors.white,
    fontSize: 15,
    height: 1.5,
  );
  bool _expanded = false, _overflows = false;
  Object? _measurement;
  Object get _storage =>
      ('chat-message-expansion', widget.messageId, widget.text);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _expanded =
        PageStorage.maybeOf(
          context,
        )?.readState(context, identifier: _storage) ==
        true;
  }

  @override
  void didUpdateWidget(covariant ChatExpandableText old) {
    super.didUpdateWidget(old);
    if (old.messageId != widget.messageId || old.text != widget.text) {
      _measurement = null;
      _expanded =
          PageStorage.maybeOf(
            context,
          )?.readState(context, identifier: _storage) ==
          true;
    }
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    PageStorage.maybeOf(
      context,
    )?.writeState(context, _expanded, identifier: _storage);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context),
          direction = contentDirectionOr(context, widget.text);
      final measurement = (
        widget.text,
        constraints.maxWidth,
        scaler,
        direction,
      );
      if (measurement != _measurement) {
        _measurement = measurement;
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: _style),
          maxLines: 6,
          textScaler: scaler,
          textDirection: direction,
        )..layout(maxWidth: constraints.maxWidth);
        _overflows = painter.didExceedMaxLines;
        painter.dispose();
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        textDirection: direction,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_expanded)
            SelectionArea(
              child: Text(widget.text, style: _style, textDirection: direction),
            )
          else
            Text(
              widget.text,
              style: _style,
              textDirection: direction,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
            ),
          if (_overflows)
            TextButton(
              onPressed: _toggle,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                _expanded ? context.l10n.readLess : context.l10n.readMore,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      );
    },
  );
}
