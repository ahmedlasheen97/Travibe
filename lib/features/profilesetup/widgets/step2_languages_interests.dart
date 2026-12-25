import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/features/profilesetup/widgets/setup_skip_button.dart';
import 'package:travibe/features/profilesetup/data/reference_item.dart';
import 'package:travibe/features/profilesetup/widgets/catalog_status_view.dart';
import 'package:travibe/features/profilesetup/widgets/featured_option_chips.dart';
import 'package:travibe/l10n/l10n.dart';

/// "Add Another" language chip; hidden until custom languages are supported.
const showAddAnotherLanguage = false;

/// Step 2 chips come from `/reference/languages` and `/reference/interests`
/// (Figma's featured options first, the rest behind "Show More"); selections
/// are catalog slugs.
class Step2LanguagesInterests extends StatefulWidget {
  final ReferenceCatalog languageCatalog;
  final ReferenceCatalog interestCatalog;
  final ValueChanged<ReferenceKind> onRetry;
  final List<String> selectedLanguages;
  final ValueChanged<List<String>> onLanguagesChanged;
  final List<String> selectedInterests;
  final ValueChanged<List<String>> onInterestsChanged;
  final VoidCallback onNext;
  final VoidCallback? onSkip;
  final bool isSaving;

  const Step2LanguagesInterests({
    super.key,
    required this.languageCatalog,
    required this.interestCatalog,
    required this.onRetry,
    required this.selectedLanguages,
    required this.onLanguagesChanged,
    required this.selectedInterests,
    required this.onInterestsChanged,
    required this.onNext,
    this.onSkip,
    required this.isSaving,
  });

  @override
  State<Step2LanguagesInterests> createState() =>
      _Step2LanguagesInterestsState();
}

class _Step2LanguagesInterestsState extends State<Step2LanguagesInterests> {
  static final int _maxLanguages = ReferenceKind.languages.limit;
  static final int _maxInterests = ReferenceKind.interests.limit;

  void _toggleLanguage(String value) {
    if (widget.isSaving) return;
    final current = List<String>.from(widget.selectedLanguages);
    if (current.contains(value)) {
      current.remove(value);
    } else if (current.length < _maxLanguages) {
      current.add(value);
    } else {
      TravibeToast.show(
        context,
        TravibeToastData.error(
          context.l10n.canSelectUpLanguages(_maxLanguages),
        ),
      );
      return;
    }
    widget.onLanguagesChanged(current);
  }

  void _toggleInterest(String value) {
    if (widget.isSaving) return;
    final current = List<String>.from(widget.selectedInterests);
    if (current.contains(value)) {
      current.remove(value);
    } else if (current.length < _maxInterests) {
      current.add(value);
    } else {
      TravibeToast.show(
        context,
        TravibeToastData.error(
          context.l10n.canSelectUpInterests(_maxInterests),
        ),
      );
      return;
    }
    widget.onInterestsChanged(current);
  }

  /// Catalog chips, or the catalog's loading/empty state.
  Widget _options(
    ReferenceKind kind,
    ReferenceCatalog catalog,
    List<String> selected,
    ValueChanged<String> toggle, {
    Widget? trailing,
  }) {
    if (catalog.status != CatalogStatus.loaded || catalog.items.isEmpty) {
      return CatalogStatusView(
        catalog: catalog,
        onRetry: () => widget.onRetry(kind),
      );
    }
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FeaturedOptionChips(
          kind: kind,
          options: [
            for (final item in catalog.items)
              (slug: item.slug, label: item.label(language)),
          ],
          selected: selected,
          onToggle: toggle,
          enabled: !widget.isSaving,
          keyPrefix: 'setup-${kind.path}',
        ),
        if (trailing != null) ...[const SizedBox(height: 10), trailing],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Spacing follows Figma (docs/figma/profile/setup_step2.png).
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        const SizedBox(height: 30),
        _SectionTitle(context.l10n.languagesSpoken),
        const SizedBox(height: 6),
        _SectionSubtitle(context.l10n.selectLanguagesSpeakMax(_maxLanguages)),
        const SizedBox(height: 16),
        _options(
          ReferenceKind.languages,
          widget.languageCatalog,
          widget.selectedLanguages,
          _toggleLanguage,
          trailing: showAddAnotherLanguage ? _addAnotherChip() : null,
        ),
        const SizedBox(height: 32),
        _SectionTitle(context.l10n.interests),
        const SizedBox(height: 6),
        _SectionSubtitle(context.l10n.whatExcitesMostMax(_maxInterests)),
        const SizedBox(height: 16),
        _options(
          ReferenceKind.interests,
          widget.interestCatalog,
          widget.selectedInterests,
          _toggleInterest,
        ),
        const SizedBox(height: 40),
        CustomButton(
          title: widget.isSaving
              ? context.l10n.commonSavingDots
              : context.l10n.commonNext,
          onPressed: widget.isSaving ? null : widget.onNext,
        ),
        if (widget.onSkip != null) ...[
          const SizedBox(height: 16),
          SetupSkipButton(onPressed: widget.onSkip),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _addAnotherChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF3B3B3B)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.add_rounded, color: Colors.white70, size: 16),
          SizedBox(width: 4),
          Text(
            context.l10n.addAnother,
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: Colors.white,
      fontSize: 18,
      height: 24 / 18,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _SectionSubtitle extends StatelessWidget {
  const _SectionSubtitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: DarkColors.greyColor,
      fontSize: 14,
      height: 20 / 14,
    ),
  );
}
