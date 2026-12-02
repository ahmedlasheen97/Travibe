import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';

void main() {
  Future<void> show(WidgetTester tester, double width, Widget field) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Scaffold(body: Column(children: [field])),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double boxHeight(WidgetTester tester) =>
      tester.getSize(find.byType(TextField)).height;

  for (final width in [375.0, 390.0, 430.0]) {
    testWidgets('single-line fields are fieldHeight tall at $width', (
      tester,
    ) async {
      await show(tester, width, const CustomTextField(title: 'Email'));
      final expected = AppSizes.fieldHeight;
      expect(expected, greaterThanOrEqualTo(52));
      if (width <= 390) expect(expected, 52);
      if (width == 430) expect(expected, closeTo(52 * 430 / 390, .01));
      expect(boxHeight(tester), closeTo(expected, .01));

      await show(
        tester,
        width,
        const CustomTextField(
          title: 'Password',
          passwordVisibilityToggle: true,
        ),
      );
      expect(boxHeight(tester), closeTo(expected, .01));

      await show(
        tester,
        width,
        const CustomTextField(
          title: 'Problem',
          reservePrefixSpace: false,
          minLines: AppSizes.fieldMultilineMinLines,
          maxLines: AppSizes.fieldMultilineMaxLines,
        ),
      );
      expect(boxHeight(tester), greaterThan(expected + 40));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('error text sits below an unchanged 52 box', (tester) async {
    await show(tester, 390, const CustomTextField(title: 'Email'));
    final plain = tester.getSize(find.byType(InputDecorator));
    await show(
      tester,
      390,
      const CustomTextField(title: 'Email', errorText: 'Invalid email'),
    );
    final error = tester.getRect(find.text('Invalid email'));
    final field = tester.getRect(find.byType(TextField));
    expect(error.top, greaterThanOrEqualTo(field.top + plain.height - .01));
  });

  testWidgets('2x text grows the box instead of clipping', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await show(
      tester,
      375,
      const CustomTextField(title: 'Email', hintText: 'h'),
    );
    expect(boxHeight(tester), greaterThanOrEqualTo(AppSizes.fieldHeight));
    expect(tester.takeException(), isNull);
  });
}
