import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/core/widgets/dashed_avatar_picker.dart';
import 'package:travibe/features/auth/screens/sign_up_screen.dart';
import 'package:travibe/features/profile/data/profile_repo.dart';
import 'package:travibe/features/profilesetup/cubit/profile_setup_cubit.dart';
import 'package:travibe/features/profilesetup/data/profile_setup_repo.dart';
import 'package:travibe/features/profilesetup/screens/profile_setup_screen.dart';

import 'profilesetup/identity_photo_test.dart' show SetupApi, Photos, Upload;

/// Sign Up and Profile Setup step 1 fit a 375×667 phone without scrolling;
/// figma_layout_unchanged_test.dart pins the 390×844 layout.
void main() {
  setUpAll(() async {
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      await (FontLoader('Plus Jakarta Sans')..addFont(
            rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'),
          ))
          .load();
    }
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('short-screen');
  });
  tearDown(() => PreferencesManager().clear());

  Widget setup() {
    final upload = Upload();
    addTearDown(upload.close);
    return ProfileSetupScreen(
      createCubit: (_) => ProfileSetupCubit(
        repo: ProfileSetupRepo(apiService: SetupApi()),
        profileRepo: ProfileRepo(apiService: SetupApi()),
        avatarRepo: Photos(),
        mediaUpload: upload,
      ),
    );
  }

  /// iPhone SE (20 status bar) or iPhone 14-class (47 / 34 safe areas).
  Future<void> show(WidgetTester tester, Size size, Widget screen) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    final short = size.height < 700;
    final padding = FakeViewPadding(
      top: short ? 20 : 47,
      bottom: short ? 0 : 34,
    );
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (_, _) => MaterialApp(theme: darkTheme, home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectNoScroll(WidgetTester tester) {
    for (final scrollable in tester.stateList<ScrollableState>(
      find.byType(Scrollable),
    )) {
      if (scrollable.position.axis == Axis.vertical) {
        expect(scrollable.position.maxScrollExtent, 0);
      }
    }
  }

  testWidgets('compactScale is 1 at 700 and taller, the short scale below', (
    tester,
  ) async {
    Future<double> scaleAt(double height) async {
      late double scale;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(390, height)),
          child: Builder(
            builder: (context) {
              scale = AppSizes.compactScale(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return scale;
    }

    expect(await scaleAt(667), AppSizes.shortScreenScale);
    expect(await scaleAt(699), AppSizes.shortScreenScale);
    for (final height in [700.0, 844.0, 932.0]) {
      expect(await scaleAt(height), 1);
    }
  });

  group('375x667', () {
    const size = Size(375, 667);

    testWidgets('Sign Up fits without scrolling', (tester) async {
      await show(tester, size, const SignUpScreen());
      expectNoScroll(tester);
      final button = find.widgetWithText(CustomButton, 'Sign Up');
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.getSize(button).height, 52);
      expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(667));
      expect(
        find.text('Already have an account?').hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Profile Setup step 1 fits without scrolling', (tester) async {
      await show(tester, size, setup());
      expectNoScroll(tester);
      final button = find.widgetWithText(CustomButton, 'Next');
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.getSize(button).height, 52);
      expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(667));
      // The whole avatar picker shrinks by the same scale as the gaps.
      expect(
        tester.getRect(find.byType(DashedAvatarPicker)).width,
        closeTo(DashedAvatarPicker.size * AppSizes.shortScreenScale, .01),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
