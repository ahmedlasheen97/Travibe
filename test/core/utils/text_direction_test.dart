import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/utils/text_direction.dart';

void main() {
  test('Arabic is rtl, English is ltr', () {
    expect(contentDirection('رحلة رائعة إلى دبي'), TextDirection.rtl);
    expect(contentDirection('Amazing trip to Dubai'), TextDirection.ltr);
  });

  test('mixed text follows the first strong character', () {
    expect(contentDirection('دبي Dubai was great'), TextDirection.rtl);
    expect(contentDirection('Dubai دبي كانت رائعة'), TextDirection.ltr);
  });

  test('leading digits, emoji, punctuation and spaces are skipped', () {
    expect(contentDirection('2026 🌍 — رحلتي'), TextDirection.rtl);
    expect(contentDirection('  ✈️ 3 days in Rome'), TextDirection.ltr);
    expect(contentDirection('#سفر'), TextDirection.rtl);
  });

  test('no strong character has no direction of its own', () {
    expect(contentDirection(''), isNull);
    expect(contentDirection('123 🎉 !!'), isNull);
  });
}
