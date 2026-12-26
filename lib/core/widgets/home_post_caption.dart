import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/utils/text_direction.dart';
import 'package:travibe/l10n/l10n.dart';

/// Post card caption that collapses with a visible "read more..." link and
/// expands in place (Home, Profile, Saved). No feed or transport dependencies.
class HomePostCaption extends StatefulWidget {
  const HomePostCaption({
    super.key,
    required this.text,
    required this.style,
    this.postId,
    this.collapsedLines = homeCollapsedLines,
    this.moreLabel,
  });
  final String text;
  final String? postId;
  final TextStyle style;

  /// Lines shown while collapsed, including the "read more..." link.
  final int collapsedLines;

  /// Defaults to "read more...".
  final String? moreLabel;
  static const homeCollapsedLines = 4;

  @override
  State<HomePostCaption> createState() => _HomePostCaptionState();
}

class _HomePostCaptionState extends State<HomePostCaption> {
  late final _link = TapGestureRecognizer()..onTap = _toggle;
  bool _expanded = false;
  bool _overflows = false;
  String _prefix = '';
  Object? _measurementKey;
  Object? get _storageKey => widget.postId == null
      ? null
      : ('home-caption', widget.postId, widget.text);

  void _restore() {
    final key = _storageKey;
    _expanded =
        key != null &&
        PageStorage.maybeOf(context)?.readState(context, identifier: key) ==
            true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restore();
  }

  @override
  void didUpdateWidget(covariant HomePostCaption oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.postId != oldWidget.postId || widget.text != oldWidget.text) {
      _measurementKey = null;
      _restore();
    }
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    final key = _storageKey;
    if (key != null) {
      PageStorage.maybeOf(
        context,
      )?.writeState(context, _expanded, identifier: key);
    }
  }

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  // Flutter's bidi engine handles runs inside a paragraph whose base
  // direction follows the caption's first strong character, not the app
  // language.
  TextDirection _direction(BuildContext context) =>
      contentDirectionOr(context, widget.text);

  TextSpan _collapsedSpan(TextStyle style, String prefix) => TextSpan(
    style: style,
    children: [
      // Assistive technology retains the complete original caption.
      TextSpan(text: '$prefix ', semanticsLabel: widget.text),
      TextSpan(
        text: widget.moreLabel ?? context.l10n.captionReadMore,
        style: const TextStyle(
          color: DarkColors.primaryColor,
          fontWeight: FontWeight.w600,
        ),
        recognizer: _link,
      ),
    ],
  );

  void _measure(
    double width,
    TextStyle style,
    TextScaler scaler,
    TextDirection direction,
    Locale? locale,
  ) {
    final key = (
      widget.text,
      widget.collapsedLines,
      widget.moreLabel,
      width,
      style,
      scaler,
      direction,
      locale,
    );
    if (key == _measurementKey) return;
    _measurementKey = key;
    final painter = TextPainter(
      text: TextSpan(text: widget.text, style: style),
      maxLines: widget.collapsedLines,
      textDirection: direction,
      textScaler: scaler,
      locale: locale,
    )..layout(maxWidth: width);
    try {
      _overflows = painter.didExceedMaxLines;
      if (!_overflows) return;
      // Search only grapheme boundaries: never split emoji/ZWJ/combining runs.
      final graphemes = widget.text.characters.toList(growable: false);
      var low = 0;
      var high = graphemes.length;
      while (low < high) {
        final middle = (low + high + 1) ~/ 2;
        final prefix = graphemes.take(middle).join().trimRight();
        painter.text = _collapsedSpan(style, prefix);
        painter.layout(maxWidth: width);
        if (painter.didExceedMaxLines) {
          high = middle - 1;
        } else {
          low = middle;
        }
      }
      _prefix = graphemes.take(low).join().trimRight();
    } finally {
      painter.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = DefaultTextStyle.of(context).style.merge(widget.style);
      final scaler = MediaQuery.textScalerOf(context);
      final direction = _direction(context);
      final locale = Localizations.maybeLocaleOf(context);
      _measure(constraints.maxWidth, style, scaler, direction, locale);
      final span = _overflows && !_expanded
          ? _collapsedSpan(style, _prefix)
          : TextSpan(
              style: style,
              children: [
                TextSpan(text: widget.text),
                if (_overflows)
                  TextSpan(
                    text: context.l10n.captionShowLess,
                    style: const TextStyle(
                      color: DarkColors.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                    recognizer: _link,
                  ),
              ],
            );
      // Full width so an rtl caption's short lines start on the right.
      final text = Text.rich(
        span,
        key: const ValueKey('home-caption-text'),
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
        maxLines: _expanded ? null : widget.collapsedLines,
        overflow: TextOverflow.clip,
      );
      return constraints.hasBoundedWidth
          ? SizedBox(width: constraints.maxWidth, child: text)
          : text;
    },
  );
}
