import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/core/theme/action_button_style.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:flutter/material.dart';
import 'package:travibe/features/profilesetup/data/reference_item.dart';
import 'package:travibe/features/profilesetup/widgets/featured_option_chips.dart';
import 'package:travibe/features/profile/data/profile_model.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/l10n/l10n.dart';

class LanguagesScreen extends StatefulWidget {
  final List<String> initiallySelected;
  final List<ProfileReference> options;

  const LanguagesScreen({
    super.key,
    required this.initiallySelected,
    required this.options,
  });

  @override
  State<LanguagesScreen> createState() => _LanguagesScreenState();
}

class _LanguagesScreenState extends State<LanguagesScreen> {
  static const int _maxSelection = 4;

  late final Set<String> _selected = widget.initiallySelected.toSet();

  void _toggle(String option) {
    setState(() {
      if (_selected.contains(option)) {
        _selected.remove(option);
      } else {
        if (_selected.length >= _maxSelection) {
          TravibeToast.show(
            context,
            TravibeToastData.info(
              context.l10n.canSelectUpLanguages(_maxSelection),
            ),
          );
          return;
        }
        _selected.add(option);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DarkColors.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            _buildTopBar(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  const SizedBox(height: 20),
                  Text(
                    context.l10n.languagesSpoken,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.selectLanguagesSpeakMax(_maxSelection),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FeaturedOptionChips(
                    kind: ReferenceKind.languages,
                    options: [
                      for (final option in widget.options)
                        (slug: option.slug, label: option.name),
                    ],
                    selected: _selected,
                    onToggle: _toggle,
                    keyPrefix: 'edit-languages',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: _buildSaveButton(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              context.l10n.languages,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: BackButtonWidget(
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: () => Navigator.pop(context, _selected.toList()),
        style: ElevatedButton.styleFrom(
          backgroundColor: DarkColors.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: ActionButtonStyle.shape,
        ),
        child: Text(context.l10n.commonSave, style: ActionButtonStyle.label),
      ),
    );
  }
}
