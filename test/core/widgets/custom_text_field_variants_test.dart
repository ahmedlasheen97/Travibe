import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/app_styles.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: ListView(children: [child])),
      ),
    ),
  );

  testWidgets('required title uses the Login label style and a red asterisk', (
    tester,
  ) async {
    await show(
      tester,
      const CustomTextField(title: 'Full Name', isRequired: true),
    );
    final label = tester.widget<Text>(find.text('Full Name *'));
    expect(label.style, AppStyles.smallSubtitlesStyles);
    expect(
      ((label.textSpan! as TextSpan).children!.single as TextSpan).style!.color,
      DarkColors.dangerColor,
    );
    expect(find.bySemanticsLabel('Full Name, required'), findsOneWidget);
  });

  testWidgets('multi-line field keeps the shared style with an n/max counter', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await show(
      tester,
      CustomTextField(
        fieldKey: const ValueKey('bio'),
        title: 'Bio',
        controller: controller,
        maxLength: 10,
        reservePrefixSpace: false,
        minLines: AppSizes.fieldMultilineMinLines,
        maxLines: AppSizes.fieldMultilineMaxLines,
      ),
    );
    final single = tester.getSize(find.byType(TextField)).height;
    expect(find.byKey(const ValueKey('bio')), findsOneWidget);
    expect(find.text('0/10'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('bio')), 'x' * 15);
    await tester.pump();
    expect(controller.text.length, 10);
    expect(find.text('10/10'), findsOneWidget);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.cursorColor, Colors.white);
    expect(field.keyboardType, TextInputType.multiline);
    expect(field.decoration!.fillColor, const Color(0xFF171717));
    expect(field.decoration!.errorStyle!.color, DarkColors.dangerColor);

    // Taller than a one-line field drawn by the same widget.
    await show(tester, const CustomTextField(title: 'Name'));
    expect(
      single,
      greaterThan(tester.getSize(find.byType(TextField)).height * 2),
    );
  });
}
