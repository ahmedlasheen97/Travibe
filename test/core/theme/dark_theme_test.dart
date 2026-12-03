import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/theme/dark_theme.dart';

/// Android vs iOS parity: everything Material would otherwise pick per
/// platform (or render white) is pinned in the app theme.
void main() {
  const font = 'Plus Jakarta Sans';
  // darkTheme reads ScreenUtil-based sizes on first access.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(
    () => ScreenUtil.configure(
      data: const MediaQueryData(size: Size(390, 844)),
      designSize: const Size(390, 844),
      minTextAdapt: false,
      splitScreenMode: false,
    ),
  );

  test('fallback SnackBar, popup menu, sheet and dialog surfaces are dark', () {
    final snack = darkTheme.snackBarTheme;
    expect(snack.backgroundColor, isNotNull);
    expect(snack.backgroundColor!.computeLuminance(), lessThan(0.1));
    expect(snack.contentTextStyle?.color, Colors.white);
    expect(snack.contentTextStyle?.fontFamily, font);
    expect(darkTheme.popupMenuTheme.color!.computeLuminance(), lessThan(0.1));
    expect(darkTheme.popupMenuTheme.textStyle?.fontFamily, font);
    expect(
      darkTheme.bottomSheetTheme.modalBackgroundColor!.computeLuminance(),
      lessThan(0.1),
    );
    expect(
      darkTheme.dialogTheme.backgroundColor!.computeLuminance(),
      lessThan(0.1),
    );
  });

  test('unstyled Text and button labels get explicit white app sizes', () {
    final text = darkTheme.textTheme;
    for (final style in [text.bodyLarge, text.bodyMedium, text.labelLarge]) {
      expect(style?.fontFamily, font);
      expect(style?.color, Colors.white);
    }
    expect(text.bodyMedium?.fontSize, 14);
    // labelLarge (TextButton default) was black 24, which oversized
    // "Sending…" in pending chat bubbles.
    expect(text.labelLarge?.fontSize, 14);
  });

  test('same ripple and page transition on Android and iOS', () {
    expect(darkTheme.splashFactory, InkRipple.splashFactory);
    final builders = darkTheme.pageTransitionsTheme.builders;
    expect(
      builders[TargetPlatform.android],
      isA<CupertinoPageTransitionsBuilder>(),
    );
    expect(
      builders[TargetPlatform.iOS],
      isA<CupertinoPageTransitionsBuilder>(),
    );
  });

  test('system bars are dark with light icons', () {
    expect(darkTheme.appBarTheme.systemOverlayStyle, appSystemOverlayStyle);
    expect(appSystemOverlayStyle.statusBarIconBrightness, Brightness.light);
    expect(appSystemOverlayStyle.statusBarBrightness, Brightness.dark);
    expect(appSystemOverlayStyle.systemNavigationBarColor, Colors.black);
    expect(
      appSystemOverlayStyle.systemNavigationBarIconBrightness,
      Brightness.light,
    );
  });

  for (final (system, expected) in [(0.8, 1.0), (1.15, 1.15), (2.0, 1.3)]) {
    testWidgets('app builder bounds system text scale $system → $expected', (
      tester,
    ) async {
      late double scale;
      SystemUiOverlayStyle? region;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(system)),
          child: MaterialApp(
            theme: darkTheme,
            builder: appChromeBuilder,
            home: Builder(
              builder: (context) {
                scale = MediaQuery.textScalerOf(context).scale(10) / 10;
                region = context
                    .findAncestorWidgetOfExactType<
                      AnnotatedRegion<SystemUiOverlayStyle>
                    >()
                    ?.value;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(scale, closeTo(expected, 1e-9));
      expect(region, appSystemOverlayStyle);
    });
  }
}
