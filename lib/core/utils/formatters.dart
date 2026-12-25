import 'package:travibe/l10n/l10n.dart';

String formatCount(int count) {
  String trimmed(double value) =>
      value.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');

  final l10n = L10n.current;
  if (count >= 1000000) return l10n.countMillions(trimmed(count / 1000000));
  if (count >= 1000) return l10n.countThousands(trimmed(count / 1000));
  return '$count';
}

/// "1 Like", "2 Likes", "1.2K Likes" from a plural [message] such as
/// `l10n.likesCount`. [count] is an int or an already formatted count.
String countLabel(
  Object count,
  String Function(num count, String text) message,
) {
  final text = count is int ? formatCount(count) : '$count';
  final number = count is int ? count : int.tryParse(text) ?? 1000;
  // Shortened counts ("1.2K") take the plural of a round number.
  return message(number >= 1000 ? 1000 : number, text);
}

String timeAgo(DateTime? date) {
  if (date == null) return '';
  final diff = DateTime.now().difference(date);

  final l10n = L10n.current;
  if (diff.inMinutes < 1) return l10n.timeNow;
  if (diff.inMinutes < 60) return l10n.timeMinutes(diff.inMinutes);
  if (diff.inHours < 24) return l10n.timeHours(diff.inHours);
  if (diff.inDays < 7) return l10n.timeDays(diff.inDays);
  return l10n.timeWeeks(diff.inDays ~/ 7);
}
