import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/limited_chip_wrap.dart';
import 'package:travibe/features/buddies/widgets/buddies_traveler_card.dart';
import 'package:travibe/features/profile/widgets/about_section.dart';

void main() {
  group('visibleChipCount', () {
    int count(List<double> widths, {double more = 30}) => visibleChipCount(
      widths: widths,
      maxWidth: 100,
      spacing: 10,
      maxLines: 2,
      overflowWidth: (_) => more,
    );

    test('everything fits: all chips, no overflow', () {
      // Line 1: 40+10+40 = 90; line 2: 40+10+40.
      expect(count([40, 40, 40, 40]), 4);
      expect(count([]), 0);
    });

    test('overflow leaves room for "+N" at the end of line 2', () {
      // Two lines hold 4 chips; "+N" (30) needs one of line 2's chips.
      expect(count([40, 40, 40, 40, 40]), 3);
      // "+N" fits after the 4th chip only when small enough.
      expect(count([40, 40, 40, 20, 40], more: 20), 4);
    });

    test('an over-wide chip takes a line of its own', () {
      expect(count([150, 150, 40]), 1);
    });
  });

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: Padding(padding: const EdgeInsets.all(20), child: child),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final many = [for (var i = 1; i <= 20; i++) 'Interest number $i'];

  double rows(WidgetTester tester, Type chip) {
    final tops = {
      for (final element in find.byType(chip).evaluate())
        tester.getTopLeft(find.byWidget(element.widget)).dy,
    };
    return tops.length.toDouble();
  }

  testWidgets('few interests: all shown, no "+N"', (tester) async {
    await pump(
      tester,
      const ChipsRow(items: ['Hiking', 'Food'], limitTitle: 'Interests'),
    );
    expect(find.text('Hiking'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.byKey(const ValueKey('chips-overflow')), findsNothing);
  });

  testWidgets('many interests: two lines ending in "+N"; tap opens a sheet '
      'with all of them', (tester) async {
    await pump(tester, ChipsRow(items: many, limitTitle: 'Interests'));
    final shown = find.byType(ProfileChip).evaluate().length - 1;
    expect(shown, greaterThan(0));
    expect(find.text('+${many.length - shown}'), findsOneWidget);
    expect(rows(tester, ProfileChip), 2);
    // "+N" is the last chip of the last line.
    final more = tester.getTopLeft(find.text('+${many.length - shown}'));
    final last = tester.getTopLeft(find.text(many[shown - 1]));
    expect(more.dy, last.dy);
    expect(more.dx, greaterThan(last.dx));

    await tester.tap(find.byKey(const ValueKey('chips-overflow')));
    await tester.pumpAndSettle();
    final sheet = find.byKey(const ValueKey('all-chips-sheet'));
    expect(sheet, findsOneWidget);
    for (final item in [many.first, many.last]) {
      expect(
        find.descendant(of: sheet, matching: find.text(item)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: sheet, matching: find.byType(ProfileChip)),
      findsNWidgets(many.length),
    );
  });

  testWidgets('without limitTitle (languages) everything wraps freely', (
    tester,
  ) async {
    await pump(tester, ChipsRow(items: many));
    expect(find.byType(ProfileChip), findsNWidgets(many.length));
    expect(find.byKey(const ValueKey('chips-overflow')), findsNothing);
  });

  testWidgets('Buddies "+N" is display-only (no sheet)', (tester) async {
    await pump(
      tester,
      SizedBox(
        width: 200,
        child: LimitedChipWrap(
          items: many,
          spacing: 4,
          runSpacing: 8,
          chipBuilder: (_, label) => BuddiesInterestChip(label: label),
          chipWidth: BuddiesInterestChip.widthOf,
        ),
      ),
    );
    expect(rows(tester, BuddiesInterestChip), 2);
    final overflow = find.byKey(const ValueKey('chips-overflow'));
    expect(overflow, findsOneWidget);
    expect(
      find.descendant(of: overflow, matching: find.byType(GestureDetector)),
      findsNothing,
    );
    await tester.tap(overflow, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('all-chips-sheet')), findsNothing);
  });
}
