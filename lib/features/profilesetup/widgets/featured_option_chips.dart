import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/show_more_toggle.dart';
import 'package:travibe/core/widgets/travibe_choice_chip.dart';
import 'package:travibe/features/profilesetup/data/featured_options.dart';
import 'package:travibe/features/profilesetup/data/reference_item.dart';

/// One selectable option: server [slug] and its display [label].
typedef ChipOption = ({String slug, String label});

/// Choice chips for a reference catalog in Figma order: the featured options
/// (plus any selected outside them), then "Show More" for the rest when
/// [kind] is expandable. Used by profile setup and Edit Profile.
class FeaturedOptionChips extends StatefulWidget {
  const FeaturedOptionChips({
    super.key,
    required this.kind,
    required this.options,
    required this.selected,
    required this.onToggle,
    this.enabled = true,
    this.keyPrefix,
  });
  final ReferenceKind kind;
  final List<ChipOption> options;
  final Iterable<String> selected;
  final ValueChanged<String> onToggle;
  final bool enabled;

  /// Chip keys become `ValueKey('$keyPrefix-$slug')` when set.
  final String? keyPrefix;

  @override
  State<FeaturedOptionChips> createState() => _FeaturedOptionChipsState();
}

class _FeaturedOptionChipsState extends State<FeaturedOptionChips> {
  bool _expanded = false;

  /// Selected options outside the featured set, kept next to it. Only updated
  /// while collapsed, so chips don't jump while the full list is open.
  final _pinned = <String>{};

  void _toggleExpanded() => setState(() {
    if (_expanded) _pinned.addAll(widget.selected);
    _expanded = !_expanded;
  });

  @override
  Widget build(BuildContext context) {
    if (!_expanded) _pinned.addAll(widget.selected);
    final config = featuredOptions(widget.kind);
    final labels = {for (final o in widget.options) o.slug: o.label};
    final split = splitFeatured(
      labels.keys.toList(),
      config.featured,
      pinned: _pinned,
    );
    final canExpand = config.expandable && split.more.isNotEmpty;
    final visible = [...split.shown, if (canExpand && _expanded) ...split.more];
    final selected = widget.selected.toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final slug in visible)
              TravibeChoiceChip(
                key: widget.keyPrefix == null
                    ? null
                    : ValueKey('${widget.keyPrefix}-$slug'),
                label: labels[slug]!,
                selected: selected.contains(slug),
                onTap: widget.enabled ? () => widget.onToggle(slug) : null,
              ),
          ],
        ),
        if (canExpand) ...[
          const SizedBox(height: 8),
          ShowMoreToggle(expanded: _expanded, onPressed: _toggleExpanded),
        ],
      ],
    );
  }
}
