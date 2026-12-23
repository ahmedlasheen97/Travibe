import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show Bidi;

// Strong characters are letters. intl's Bidi alone would treat emoji as
// ltr (their UTF-16 surrogates fall in its ltr range), so it only
// classifies the first letter.
final _letter = RegExp(r'\p{L}', unicode: true);

/// The direction of user-written [text], taken from its first strong
/// character (Arabic/Hebrew → rtl, Latin etc. → ltr). Digits, emoji and
/// punctuation are skipped. Null when there is no strong character, so the
/// caller can fall back to the ambient [Directionality].
TextDirection? contentDirection(String text) {
  final first = _letter.firstMatch(text)?.group(0);
  if (first == null) return null;
  return Bidi.startsWithRtl(first) ? TextDirection.rtl : TextDirection.ltr;
}

/// [contentDirection], or the ambient direction when [text] has none.
TextDirection contentDirectionOr(BuildContext context, String text) =>
    contentDirection(text) ?? Directionality.of(context);
