import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';
import 'package:travibe/core/widgets/dashed_avatar_picker.dart';
import 'package:travibe/features/auth/screens/sign_up_screen.dart';
import 'package:travibe/features/profile/data/profile_repo.dart';
import 'package:travibe/features/profilesetup/cubit/profile_setup_cubit.dart';
import 'package:travibe/features/profilesetup/data/profile_setup_repo.dart';
import 'package:travibe/features/profilesetup/screens/profile_setup_screen.dart';

import 'profilesetup/identity_photo_test.dart' show SetupApi, Photos, Upload;

/// On 390×844 Sign Up and Profile Setup step 1 keep the Figma layout pixel
/// for pixel (the short-screen tightening in short_screen_fit_test.dart must
/// not touch them). A separate file, so AppSizes' one-time `static final`
/// sizes are computed for this screen size.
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

  List<Rect> fields(WidgetTester tester) => [
    for (final element in find.byType(CustomTextField).evaluate())
      tester.getRect(find.byWidget(element.widget)),
  ];

  void expectRect(Rect actual, Rect expected) {
    for (final (a, e) in [
      (actual.left, expected.left),
      (actual.top, expected.top),
      (actual.right, expected.right),
      (actual.bottom, expected.bottom),
    ]) {
      expect(a, closeTo(e, .05));
    }
  }

  group('390x844 keeps the Figma layout', () {
    const size = Size(390, 844);

    testWidgets('Sign Up is unchanged', (tester) async {
      await show(tester, size, const SignUpScreen());
      expectNoScroll(tester);
      final rects = fields(tester);
      expect(rects, hasLength(3));
      expectRect(rects[0], const Rect.fromLTRB(16, 231, 374, 320));
      expectRect(rects[1], const Rect.fromLTRB(16, 340, 374, 429));
      expectRect(rects[2], const Rect.fromLTRB(16, 449, 374, 538));
      expectRect(
        tester.getRect(find.widgetWithText(CustomButton, 'Sign Up')),
        const Rect.fromLTRB(16, 636.2, 374, 688.2),
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Profile Setup step 1 is unchanged', (tester) async {
      await show(tester, size, setup());
      expectNoScroll(tester);
      final rects = fields(tester);
      expect(rects, hasLength(2));
      expectRect(rects[0], const Rect.fromLTRB(16, 363, 374, 452));
      expectRect(rects[1], const Rect.fromLTRB(16, 468, 374, 557));
      expectRect(
        tester.getRect(find.widgetWithText(CustomButton, 'Next')),
        const Rect.fromLTRB(16, 721, 374, 773),
      );
      expectRect(
        tester.getRect(find.byType(DashedAvatarPicker)),
        const Rect.fromLTRB(131, 149, 259, 277),
      );
      await tester.pumpWidget(const SizedBox());
    });
  });
}
