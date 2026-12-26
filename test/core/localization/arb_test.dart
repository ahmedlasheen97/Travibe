import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The two translation files stay complete, and no new text is hardcoded.
void main() {
  Map<String, dynamic> read(String code) =>
      jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
          as Map<String, dynamic>;
  final en = read('en'), ar = read('ar');
  Iterable<String> keys(Map<String, dynamic> arb) =>
      arb.keys.where((key) => !key.startsWith('@'));

  test('English and Arabic have the same keys', () {
    expect(keys(ar).toSet().difference(keys(en).toSet()), isEmpty);
    expect(keys(en).toSet().difference(keys(ar).toSet()), isEmpty);
  });

  test('both use the same placeholders', () {
    for (final key in keys(en)) {
      final names =
          ((en['@$key'] as Map?)?['placeholders'] as Map?)?.keys ?? const [];
      for (final name in names) {
        final used = RegExp('\\{$name[},]');
        expect(en[key], matches(used), reason: '$key: {$name} in English');
        // Raw English API words, left out of the Arabic on purpose.
        if (name == 'path' || name == 'people') continue;
        expect(ar[key], matches(used), reason: '$key: {$name} in Arabic');
      }
    }
  });

  test('Arabic texts are translated and use 0-9', () {
    final latinOnly = {
      for (final key in keys(ar))
        if (!RegExp('[\u0600-\u06FF]').hasMatch(ar[key] as String) &&
            RegExp(
              '[A-Za-z]{2,}',
            ).hasMatch((ar[key] as String).replaceAll(RegExp(r'\{\w+\}'), '')))
          key: ar[key],
    };
    expect(latinOnly.keys, unorderedEquals(['google', 'apple']));
    for (final key in keys(ar)) {
      expect(ar[key], isNot(matches(RegExp('[\u0660-\u0669]'))), reason: key);
    }
  });

  test('widgets have no hardcoded English text', () {
    // A sentence or a capitalised word given straight to something visible.
    final visible = RegExp(
      r"""(?:\bText\(\s*|\b(?:title|label|hintText|labelText|tooltip|semanticLabel|semanticsLabel|message|subtitle|errorText|helperText|confirmLabel|cancelLabel|actionLabel):\s*)(?:const\s+)?'((?:[^'\\]|\\.)*[A-Za-z]{2,}(?:[^'\\]|\\.)*)'""",
    );
    // Font sample and product name; the same in both languages.
    const allowed = {'Aa', 'Travibe'};
    final found = <String>[];
    for (final file in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart') || file.path.contains('lib/l10n/')) {
        continue;
      }
      final code = file
          .readAsLinesSync()
          .where((line) => !line.trimLeft().startsWith('//'))
          .join('\n');
      for (final match in visible.allMatches(code)) {
        final text = match[1]!;
        // Only letters outside `$name` and `${...}` are text.
        final words = text
            .replaceAll(RegExp(r'\$\{[^}]*(?:\}|$)|\$\w+'), '')
            .replaceAll(RegExp(r'\\u\{?[0-9A-Fa-f]+\}?'), '');
        if (allowed.contains(text) || !RegExp('[A-Za-z]{2,}').hasMatch(words)) {
          continue;
        }
        found.add('${file.path}: $text');
      }
    }
    expect(found, isEmpty);
  });
}
