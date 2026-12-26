import 'package:travibe/l10n/l10n.dart';

/// Shape rules from ProfileSetupRequest; availability is server-authoritative.
abstract final class ProfileIdentityValidation {
  static String? fullName(String value) {
    final text = value.trim();
    if (text.isEmpty) return L10n.current.fullNameRequired;
    if (text.runes.length > 255) return L10n.current.useAtMost255Characters;
    return null;
  }

  static String? username(String value) {
    final text = value.trim();
    if (text.isEmpty) return L10n.current.usernameIsRequired;
    if (text.length < 3 || text.runes.length > 30) {
      return L10n.current.use330Characters;
    }
    if (!RegExp(r'^[a-zA-Z0-9_][a-zA-Z0-9_.]*[a-zA-Z0-9_]$').hasMatch(text)) {
      return L10n.current.useLettersNumbersUnderscoresOrDots;
    }
    return null;
  }
}
