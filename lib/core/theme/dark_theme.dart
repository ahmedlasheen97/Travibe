import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:travibe/core/theme/app_font.dart';
import 'package:travibe/core/theme/action_button_style.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/bottom_nav_style.dart';

import 'package:travibe/core/theme/dark_colors.dart';

ThemeData darkTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  fontFamily: 'Plus Jakarta Sans',
  fontFamilyFallback: appFontFallback,
  colorScheme: ColorScheme.dark(
    primaryContainer: Color(0xFF0A0A0A),
    secondary: Color(0XFFC6C6C6),
  ),
  scaffoldBackgroundColor: Color(0xFF0A0A0A),
  primaryColor: DarkColors.primaryColor,
  appBarTheme: AppBarTheme(
    backgroundColor: Color(0xFF0A0A0A),
    centerTitle: true,
    foregroundColor: Colors.white,
    // Light status-bar icons on every AppBar, Android and iOS alike.
    systemOverlayStyle: appSystemOverlayStyle,
    //titleTextStyle: TextStyle(fontSize: AppSizes.sp16, fontWeight: FontWeight.w700, color: Color(0xFF141414)),
  ),
  progressIndicatorTheme: ProgressIndicatorThemeData(color: Colors.white),
  // Android defaults to InkSparkle and its own zoom transition; keep the iOS
  // look (plain ripple, horizontal slide) on both platforms.
  splashFactory: InkRipple.splashFactory,
  splashColor: Color(0x1FFFFFFF),
  highlightColor: Color(0x0FFFFFFF),
  pageTransitionsTheme: PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  ),
  // Fallbacks for any Material surface not drawn by our own widgets: never
  // the white M3 inverse-surface SnackBar or light popup/sheet surfaces.
  snackBarTheme: SnackBarThemeData(
    backgroundColor: DarkColors.toastInfo,
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    actionTextColor: DarkColors.primaryColor,
    contentTextStyle: TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontFamilyFallback: appFontFallback,
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
    ),
  ),
  popupMenuTheme: PopupMenuThemeData(
    color: DarkColors.darkgreyColor,
    surfaceTintColor: Colors.transparent,
    elevation: 8,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    textStyle: TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontFamilyFallback: appFontFallback,
      color: Colors.white,
      fontSize: 14,
    ),
  ),
  bottomSheetTheme: BottomSheetThemeData(
    backgroundColor: Color(0xFF0A0A0A),
    modalBackgroundColor: Color(0xFF0A0A0A),
    surfaceTintColor: Colors.transparent,
    showDragHandle: false,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: DarkColors.darkgreyColor,
    surfaceTintColor: Colors.transparent,
  ),
  // appBarTheme: AppBarTheme(
  //   backgroundColor: Color(0xFFF6F7F9),
  //   titleTextStyle: TextStyle(
  //     color: Color(0xFF161F1B),
  //     fontSize: 20,
  //   ),
  //   centerTitle: true,
  //   iconTheme: IconThemeData(
  //     color: Color(0xFF161F1B),
  //   ),
  // ),
  // switchTheme: SwitchThemeData(
  //   trackColor: WidgetStateProperty.resolveWith((states) {
  //     if (states.contains(WidgetState.selected)) {
  //       return Color(0xFF15B86C);
  //     }
  //     return Colors.white;
  //   }),
  //   thumbColor: WidgetStateProperty.resolveWith((states) {
  //     if (states.contains(WidgetState.selected)) {
  //       return Colors.white;
  //     }
  //     return Color(0xFF9E9E9E);
  //   }),
  //   trackOutlineColor: WidgetStateProperty.resolveWith((states) {
  //     if (states.contains(WidgetState.selected)) {
  //       return Colors.transparent;
  //     }
  //     return Color(0xFF9E9E9E);
  //   }),
  //   trackOutlineWidth: WidgetStateProperty.resolveWith((states) {
  //     if (states.contains(WidgetState.selected)) {
  //       return 0;
  //     }
  //     return 2;
  //   }),
  // ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: DarkColors.primaryColor,
      foregroundColor: Color(0xFFFFFCFC),
      textStyle: TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontFamilyFallback: appFontFallback,
        fontSize: ActionButtonStyle.fontSize,
        fontWeight: FontWeight.w400,
      ),
      shape: ActionButtonStyle.shape,
      minimumSize: Size.fromHeight(48),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: DarkColors.primaryColor),
  ),
  // floatingActionButtonTheme: FloatingActionButtonThemeData(
  //   backgroundColor: Color(0xFF15B86C),
  //   foregroundColor: Color(0xFFFFFCFC),
  //   extendedTextStyle: TextStyle(
  //     fontSize: 14,
  //     fontWeight: FontWeight.w500,
  //   ),
  // ),
  textTheme: TextTheme(
    displaySmall: TextStyle(
      fontSize: 24,
      color: Color(0xFF161F1B),
      fontWeight: FontWeight.w400,
    ),
    displayMedium: TextStyle(
      fontSize: 28,
      color: Color(0xFF161F1B),
      fontWeight: FontWeight.w400,
    ),
    displayLarge: TextStyle(
      fontSize: 32,
      color: Color(0xFF161F1B),
      fontWeight: FontWeight.w400,
    ),
    titleSmall: TextStyle(
      color: Color(0xFF3A4640),
      fontSize: 14,
      fontWeight: FontWeight.w400,
    ),
    titleMedium: TextStyle(
      color: Color(0xFF161F1B),
      fontSize: 16,
      fontWeight: FontWeight.w400,
    ),
    titleLarge: TextStyle(
      color: Colors.white,
      fontSize: 16,
      // AppBar merges this into local title styles, including Login/Sign Up.
      decoration: TextDecoration.none,
      overflow: TextOverflow.ellipsis,
      fontWeight: FontWeight.w400,
    ),
    labelSmall: TextStyle(
      fontWeight: FontWeight.w400,
      color: Color(0xFF161F1B),
      fontSize: 20,
    ),
    labelMedium: TextStyle(color: Colors.black, fontSize: 16),
    // TextButton/menu labels default to this. It was black 24, which made any
    // button Text without an explicit size (e.g. "Sending…") oversized.
    labelLarge: TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    // Unstyled Texts: explicit white Plus Jakarta Sans sizes, not M3 defaults.
    bodyLarge: TextStyle(color: Colors.white, fontSize: 16),
    bodyMedium: TextStyle(color: Colors.white, fontSize: 14),
    bodySmall: TextStyle(color: Color(0xFFBDBCBB), fontSize: 12),
  ),
  inputDecorationTheme: InputDecorationTheme(
    hintStyle: TextStyle(color: Color(0xFF9E9E9E)),
    filled: true,
    fillColor: Color(0xFFFFFFFF),
    focusColor: Color(0xFFD1DAD6),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
      borderSide: BorderSide(
        color: DarkColors.dangerColor,
        width: AppSizes.fieldBorderWidth,
      ),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
      borderSide: BorderSide(
        color: DarkColors.dangerColor,
        width: AppSizes.fieldBorderWidth,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
      borderSide: BorderSide(
        color: Color(0xFF595966),
        width: AppSizes.fieldBorderWidth,
      ),
    ),
    errorStyle: TextStyle(color: DarkColors.dangerColor),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
      borderSide: BorderSide(
        color: Color(0xFF595966),
        width: AppSizes.fieldBorderWidth,
      ),
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
      borderSide: BorderSide(
        color: Color(0xFF595966),
        width: AppSizes.fieldBorderWidth,
      ),
    ),
  ),
  // checkboxTheme: CheckboxThemeData(
  //   side: BorderSide(
  //     color: Color(0xFFD1DAD6),
  //     width: 2,
  //   ),
  //   shape: RoundedRectangleBorder(
  //     borderRadius: BorderRadius.circular(4),
  //   ),
  // ),
  // iconTheme: IconThemeData(
  //   color: Color(0xFF161F1B),
  // ),
  // listTileTheme: ListTileThemeData(
  //   titleTextStyle: TextStyle(
  //     color: Color(0xFF161F1B),
  //     fontSize: 16,
  //     fontWeight: FontWeight.w400,
  //   ),
  // ),
  // dividerTheme: DividerThemeData(color: Color(0xFFD1DAD6)),
  // textSelectionTheme: TextSelectionThemeData(
  //   cursorColor: Colors.black,
  //   selectionColor: Colors.white,
  //   selectionHandleColor: Colors.black,
  // ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: Colors.transparent, // container handles bg now
    type: BottomNavigationBarType.fixed,
    selectedItemColor: DarkColors.whiteColor,
    unselectedItemColor: DarkColors.greyColor,
    showUnselectedLabels: true,
  ),

  extensions: [
    BottomNavStyle(
      backgroundColor: Color(0x801F1F1F),
      borderColor: Color(0xff3B3B3B), // your requested border color
      borderWidth: 1,
      radius: AppSizes.r50, // your requested radius
      height: AppSizes.h95, // your requested height
    ),
  ],
);

/// Dark app chrome: light status/navigation icons over a transparent status
/// bar and a black navigation bar (Android ignores what iOS doesn't use).
const SystemUiOverlayStyle appSystemOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.black,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarDividerColor: Colors.black,
);

/// Upper bound for the system font scale so large Android/iOS accessibility
/// settings don't break fixed-height layouts.
const double kMaxAppTextScale = 1.3;

/// Wraps the whole app: bounded text scale and dark system bars by default.
Widget appChromeBuilder(BuildContext context, Widget? child) {
  final media = MediaQuery.of(context);
  return MediaQuery(
    data: media.copyWith(
      textScaler: media.textScaler.clamp(
        minScaleFactor: 1.0,
        maxScaleFactor: kMaxAppTextScale,
      ),
    ),
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: appSystemOverlayStyle,
      child: child ?? const SizedBox.shrink(),
    ),
  );
}
