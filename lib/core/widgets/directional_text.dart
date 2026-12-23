import 'package:flutter/widgets.dart';
import 'package:travibe/core/utils/text_direction.dart';

/// User-written text laid out in its own language's direction, independent
/// of the app language. Fills the available width so a short Arabic line
/// sits on the right even inside a start-aligned column.
class DirectionalText extends StatelessWidget {
  const DirectionalText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: TextAlign.start,
      textDirection: contentDirectionOr(context, text),
    ),
  );
}
