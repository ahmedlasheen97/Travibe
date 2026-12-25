import 'package:country_picker/country_picker.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/reference/nationality_labels.dart';
import 'package:travibe/l10n/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    test('every country has a nationality word in $language', () {
      final l10n = lookupAppLocalizations(Locale(language));
      final missing = [
        for (final country in CountryService().getAll())
          if (l10n.nationalityName(country.countryCode).trim().isEmpty)
            country.countryCode,
      ];
      expect(missing, isEmpty);
    });
  }

  test('Arabic uses the masculine form', () {
    final arabic = lookupAppLocalizations(const Locale('ar'));
    expect(arabic.nationalityName('EG'), 'مصري');
    expect(arabic.nationalityName('SA'), 'سعودي');
  });

  test('an unknown code falls back to the country name', () {
    expect(nationalityLabel('ZZ', countryName: 'Atlantis'), 'Atlantis');
    expect(nationalityLabel('ZZ'), 'ZZ');
  });

  test('labels use the demonym, not the country name', () {
    expect(nationalityLabel('EG', countryName: 'Egypt'), 'Egyptian');
    expect(nationalityLabel('NZ', countryName: 'New Zealand'), 'New Zealander');
    expect(nationalityLabel('PH', countryName: 'Philippines'), 'Filipino');
  });
}
