import 'package:travibe/l10n/l10n.dart';

/// Nationality (demonym) for an ISO 3166-1 alpha-2 [code], plus XK (Kosovo)
/// and AC (Ascension), in the app language. Territories without a distinct
/// nationality use the islander/resident form conventionally used for them.
/// [countryName] (then the code) only as a last resort for an unknown code.
String nationalityLabel(String code, {String? countryName}) {
  final label = L10n.current.nationalityName(code);
  return label.isEmpty ? countryName ?? code : label;
}
