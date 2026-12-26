import 'package:flutter/material.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/widgets/options_sheet.dart';
import 'package:travibe/l10n/l10n.dart';

/// Width of a chip's [label] drawn in [style] (merged onto the ambient
/// [DefaultTextStyle], as `Text` does), plus [horizontalChrome] (padding and
/// border of both sides). Rounded up so measured chips never wrap early.
double measureChipLabel(
  BuildContext context,
  String label,
  TextStyle style, {
  required double horizontalChrome,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: label,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  try {
    return painter.width.ceilToDouble() + horizontalChrome;
  } finally {
    painter.dispose();
  }
}

/// How many of [widths] fit in [maxLines] wrapped lines of [maxWidth]; when
/// not all fit, the count that still leaves room for the "+N" chip (width
/// from [overflowWidth] for N hidden) at the end of the last line.
int visibleChipCount({
  required List<double> widths,
  required double maxWidth,
  required double spacing,
  required int maxLines,
  required double Function(int hidden) overflowWidth,
}) {
  int lines(Iterable<double> chips) {
    var count = 0;
    double x = 0;
    for (final width in chips) {
      if (count == 0) {
        count = 1;
        x = width;
      } else if (x + spacing + width > maxWidth) {
        count++;
        x = width;
      } else {
        x += spacing + width;
      }
    }
    return count;
  }

  if (lines(widths) <= maxLines) return widths.length;
  for (var shown = widths.length - 1; shown > 0; shown--) {
    final hidden = widths.length - shown;
    if (lines([...widths.take(shown), overflowWidth(hidden)]) <= maxLines) {
      return shown;
    }
  }
  return 0;
}

/// [items] as wrapped chips limited to [maxLines] lines. If they don't all
/// fit, the last line ends with a "+N" chip ([overflowBuilder]); tapping it
/// calls [onOverflowTap] (e.g. [showAllChipsSheet]). Null keeps "+N"
/// display-only.
class LimitedChipWrap extends StatelessWidget {
  const LimitedChipWrap({
    super.key,
    required this.items,
    required this.chipBuilder,
    required this.chipWidth,
    required this.spacing,
    required this.runSpacing,
    this.maxLines = 2,
    this.onOverflowTap,
  });

  final List<String> items;
  final Widget Function(BuildContext context, String label) chipBuilder;

  /// Width [chipBuilder] draws [label] at; the "+N" chip uses the same chip.
  final double Function(BuildContext context, String label) chipWidth;
  final double spacing;
  final double runSpacing;
  final int maxLines;
  final VoidCallback? onOverflowTap;

  static String overflowLabel(int hidden) => '+$hidden';

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final shown = constraints.hasBoundedWidth
          ? visibleChipCount(
              widths: [for (final item in items) chipWidth(context, item)],
              maxWidth: constraints.maxWidth,
              spacing: spacing,
              maxLines: maxLines,
              overflowWidth: (hidden) =>
                  chipWidth(context, overflowLabel(hidden)),
            )
          : items.length;
      final hidden = items.length - shown;
      Widget? more;
      if (hidden > 0) {
        final chip = chipBuilder(context, overflowLabel(hidden));
        more = Semantics(
          key: const ValueKey('chips-overflow'),
          button: onOverflowTap != null,
          label: context.l10n.showAll(items.length),
          child: ExcludeSemantics(
            child: onOverflowTap == null
                ? chip
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onOverflowTap,
                    child: chip,
                  ),
          ),
        );
      }
      return Wrap(
        spacing: spacing,
        runSpacing: runSpacing,
        children: [
          for (final item in items.take(shown)) chipBuilder(context, item),
          ?more,
        ],
      );
    },
  );
}

/// Bottom sheet with every one of [items], in the same chip style.
Future<void> showAllChipsSheet(
  BuildContext context, {
  required String title,
  required List<String> items,
  required Widget Function(BuildContext context, String label) chipBuilder,
  double spacing = 8,
  double runSpacing = 8,
}) => showOptionsSheet<void>(
  context,
  isScrollControlled: true,
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .75,
    ),
    child: OptionsSheetBody(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSizes.pw20),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontSize: AppSizes.sp15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        SizedBox(height: AppSizes.h12),
        Flexible(
          child: SingleChildScrollView(
            key: const ValueKey('all-chips-sheet'),
            padding: EdgeInsets.symmetric(horizontal: AppSizes.pw20),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: spacing,
                runSpacing: runSpacing,
                children: [
                  for (final item in items) chipBuilder(context, item),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);
