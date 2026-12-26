import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:travibe/core/constants/app_languages.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/l10n/app_localizations.dart';

extension L10nContext on BuildContext {
  /// Texts in the language of this subtree; widgets rebuild when it changes.
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ??
      L10n.of(Localizations.maybeLocaleOf(this)?.languageCode);
}

abstract final class L10n {
  static final _loaded = <String, AppLocalizations>{};

  /// Texts in the app language, for code without a [BuildContext] (Cubits,
  /// repositories, notifications). Widgets use `context.l10n`.
  static AppLocalizations get current => of(PreferencesManager().getLanguage());

  static AppLocalizations of(String? code) {
    if (!AppLocalizations.supportedLocales.any(
      (locale) => locale.languageCode == code,
    )) {
      code = effectiveAppLanguage(code);
    }
    return _loaded[code!] ??= lookupAppLocalizations(Locale(code));
  }

  /// Arabic dates and times use 0-9 (Figma), like the rest of the app.
  static void useWesternDigits() =>
      DateFormat.useNativeDigitsByDefaultFor('ar', false);
}

/// Follows the phone language until the user picks one in the app.
class PhoneLanguageListener extends StatefulWidget {
  const PhoneLanguageListener({super.key, required this.child});
  final Widget child;

  @override
  State<PhoneLanguageListener> createState() => _PhoneLanguageListenerState();
}

class _PhoneLanguageListenerState extends State<PhoneLanguageListener>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    L10n.useWesternDigits();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeLocales(List<Locale>? locales) =>
      PreferencesManager().phoneLanguageChanged();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
