import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/utils/formatters.dart';
import 'package:travibe/l10n/app_localizations.dart';
import 'package:travibe/l10n/l10n.dart';

void main() {
  final l10n = L10n.of('en');
  test('only exactly one is singular', () {
    expect(countLabel(0, l10n.likesCount), '0 Likes');
    expect(countLabel(1, l10n.likesCount), '1 Like');
    expect(countLabel(2, l10n.likesCount), '2 Likes');
    expect(countLabel(1, l10n.followersCount), '1 follower');
    expect(countLabel(5, l10n.followersCount), '5 followers');
    expect(countLabel(1, l10n.repliesCount), '1 reply');
    expect(countLabel(3, l10n.repliesCount), '3 replies');
  });

  test('formats large counts and accepts pre-formatted text', () {
    expect(countLabel(1200, l10n.likesCount), '1.2K Likes');
    expect(countLabel(1000, l10n.likesCount), '1K Likes');
    expect(countLabel('1', l10n.likesCount), '1 Like');
    expect(countLabel('1.2K', l10n.likesCount), '1.2K Likes');
  });

  test('Arabic uses its own plural forms', () {
    final likes = lookupAppLocalizations(const Locale('ar')).likesCount;
    expect(countLabel(1, likes), 'إعجاب واحد');
    expect(countLabel(2, likes), 'إعجابان');
    expect(countLabel(5, likes), '5 إعجابات');
    expect(countLabel(11, likes), '11 إعجابًا');
    expect(countLabel(100, likes), '100 إعجاب');
    expect(countLabel('1.2 ألف', likes), '1.2 ألف إعجاب');
  });
}
