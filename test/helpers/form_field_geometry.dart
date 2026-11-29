import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';

/// The three phones every form screen is checked on.
const formScreenSizes = [Size(375, 667), Size(390, 844), Size(430, 932)];

/// Resizes the test view to [size] (1x DPR) and lets the page relayout.
Future<void> resizeView(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Every built [CustomTextField] fills the width inside the 16 side padding
/// (358 on the 390 Figma frame); single-line boxes are [AppSizes.fieldHeight].
void expectFormFieldGeometry(WidgetTester tester, Size size) {
  final fields = find.byType(CustomTextField);
  expect(fields, findsWidgets);
  final side = AppSizes.formSidePadding;
  for (final element in fields.evaluate()) {
    final widget = element.widget as CustomTextField;
    final input = find.descendant(
      of: find.byWidget(widget),
      matching: find.byType(TextField),
    );
    final rect = tester.getRect(input);
    final label = widget.title.isEmpty ? widget.hintText : widget.title;
    expect(rect.left, closeTo(side, .01), reason: '$label left inset');
    expect(
      size.width - rect.right,
      closeTo(side, .01),
      reason: '$label right inset',
    );
    if (size.width == AppSizes.designWidth) {
      expect(rect.width, closeTo(358, .01), reason: '$label Figma width');
      expect(side, closeTo(16, .01), reason: 'form side padding');
    }
    final multiLine = widget.maxLines > 1 && !widget.obscureText;
    if (multiLine) {
      expect(rect.height, greaterThan(AppSizes.fieldHeight), reason: label);
    } else if (widget.maxLength == null && widget.errorText == null) {
      expect(
        rect.height,
        closeTo(AppSizes.fieldHeight, .01),
        reason: '$label height',
      );
    }
  }
  expect(tester.takeException(), isNull);
}

/// Runs [expectFormFieldGeometry] on each of [formScreenSizes].
Future<void> expectFormFieldGeometryOnPhones(WidgetTester tester) async {
  for (final size in formScreenSizes) {
    await resizeView(tester, size);
    expectFormFieldGeometry(tester, size);
  }
}
