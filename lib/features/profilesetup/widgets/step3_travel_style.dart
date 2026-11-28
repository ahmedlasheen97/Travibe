import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/features/profilesetup/widgets/setup_skip_button.dart';
import 'package:travibe/features/profilesetup/data/reference_item.dart';
import 'package:travibe/features/profilesetup/widgets/catalog_status_view.dart';

/// Card artwork per `/reference/travel-styles` slug, in Figma order. Styles
/// the server adds later show [Step3TravelStyle.defaultArtworkKey]'s icon.
const travelStyleArtwork = {
  'solo_traveler': 'assets/images/profile/avatar1.png',
  'group_traveler': 'assets/images/profile/avatar2.png',
  'couple_escapes': 'assets/images/profile/avatar3.png',
  'family_traveler': 'assets/images/profile/avatar5.png',
  'backpacker': 'assets/images/profile/avatar6.png',
  'adventure_seeker': 'assets/images/profile/avatar7.png',
  'leisure_traveler': 'assets/images/profile/avatar8.png',
  'digital_nomad': 'assets/images/profile/avatar4.png',
};

/// Styles with artwork first (Figma order), then the rest in catalog order.
List<ReferenceItem> orderTravelStyles(List<ReferenceItem> items) {
  const order = travelStyleArtwork;
  final known = [
    for (final slug in order.keys) ...items.where((item) => item.slug == slug),
  ];
  return [...known, ...items.where((item) => !order.containsKey(item.slug))];
}

class Step3TravelStyle extends StatefulWidget {
  final List<String> selectedTravelStyles;
  final ValueChanged<List<String>> onTravelStylesChanged;
  final VoidCallback? onFinish;

  /// "Skip for now": leave setup incomplete (null hides it).
  final VoidCallback? onSkip;

  /// Main button label: "Continue to Home" from signup, "Done" when setup
  /// was opened from Buddies and returns there.
  final String finishLabel;
  final bool isSubmitting;
  final ReferenceCatalog catalog;
  final VoidCallback onRetry;

  const Step3TravelStyle({
    super.key,
    required this.selectedTravelStyles,
    required this.onTravelStylesChanged,
    required this.onFinish,
    this.onSkip,
    this.finishLabel = 'Continue to Home',
    required this.isSubmitting,
    required this.catalog,
    required this.onRetry,
  });

  /// Key of the generic artwork shown for slugs without an image.
  static const defaultArtworkKey = ValueKey('travel-style-default-artwork');

  @override
  State<Step3TravelStyle> createState() => _Step3TravelStyleState();
}

class _Step3TravelStyleState extends State<Step3TravelStyle> {
  static final int _maxSelection = ReferenceKind.travelStyles.limit;

  void _toggle(String label) {
    if (widget.isSubmitting) return;
    final current = List<String>.from(widget.selectedTravelStyles);
    if (current.contains(label)) {
      current.remove(label);
    } else if (current.length < _maxSelection) {
      current.add(label);
    } else {
      TravibeToast.show(
        context,
        TravibeToastData.error(
          'You can select up to $_maxSelection travel styles',
        ),
      );
      return;
    }
    widget.onTravelStylesChanged(current);
  }

  @override
  Widget build(BuildContext context) {
    final styles = orderTravelStyles(widget.catalog.items);
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      const Text(
                        'Travel Style',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'How do you love to travel? ($_maxSelection max)',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: CatalogStatusView(
                  catalog: widget.catalog,
                  onRetry: widget.onRetry,
                ),
              ),
              if (widget.catalog.status == CatalogStatus.loaded &&
                  widget.catalog.items.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.95,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final item = styles[index];
                      return _styleCard(
                        item.label(
                          Localizations.localeOf(context).languageCode,
                        ),
                        travelStyleArtwork[item.slug],
                        widget.selectedTravelStyles.contains(item.slug),
                        item.slug,
                      );
                    }, childCount: styles.length),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            12,
            24,
            widget.onSkip == null ? 20 : 8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomButton(
                title: widget.isSubmitting ? 'Saving...' : widget.finishLabel,
                onPressed: widget.onFinish,
              ),
              if (widget.onSkip != null) ...[
                const SizedBox(height: 4),
                SetupSkipButton(onPressed: widget.onSkip),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _styleCard(String label, String? image, bool isSelected, String slug) {
    return GestureDetector(
      key: ValueKey('setup-travel-style-$slug'),
      onTap: widget.isSubmitting ? null : () => _toggle(slug),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? DarkColors.primaryColor : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              child: image == null
                  ? const Center(
                      key: Step3TravelStyle.defaultArtworkKey,
                      child: Icon(
                        Icons.luggage_rounded,
                        color: DarkColors.greyColor,
                        size: 56,
                      ),
                    )
                  : Image.asset(
                      image,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
