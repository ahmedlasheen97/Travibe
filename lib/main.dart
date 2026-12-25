import 'package:travibe/features/calls/widgets/call_banner.dart';
import 'package:travibe/features/calls/widgets/call_host.dart';
import 'package:travibe/features/chats/widgets/chat_reverb_host.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:travibe/core/constants/app_languages.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/media/app_image_cache.dart';
import 'package:travibe/core/routing/router_generator.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/l10n/app_localizations.dart';
import 'package:travibe/l10n/l10n.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:travibe/core/notifications/push_notification_service.dart';
import 'package:travibe/core/notifications/push_notifications_host.dart';
import 'package:app_links/app_links.dart';
import 'package:travibe/core/deeplinks/deep_links.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  //await GoogleAuthService().initialize();

  await PreferencesManager().init();
  AppImageCache.attachToSession();

  // Subscribe early so a cold-start `travibe://posts/{id}` link is caught.
  runApp(
    MyApp(deepLinks: DeepLinkCoordinator(links: AppLinks().uriLinkStream)),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.currentUser,
    this.router,
    this.pushNotifications,
    this.deepLinks,
  });
  final CurrentUserCubit? currentUser;
  final GoRouter? router;
  final PushNotificationService? pushNotifications;

  /// `travibe://posts/{id}` links; tests omit it to stay off the platform.
  final DeepLinkCoordinator? deepLinks;

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    final router = this.router ?? RouterGenerator.router;
    final app = ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, _) => ValueListenableBuilder<String>(
        valueListenable: PreferencesManager().language,
        builder: (context, language, _) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'Travibe',
          theme: darkTheme,
          builder: (context, child) => appChromeBuilder(
            context,
            CallBannerFrame(child: child ?? const SizedBox.shrink()),
          ),
          routerConfig: router,
          // PreferencesManager picks it: the user's choice, else the phone's.
          locale: Locale(effectiveAppLanguage(language)),
          supportedLocales: [
            for (final code in kAppLanguageCodes) Locale(code),
          ],
          localeResolutionCallback: (_, _) =>
              Locale(effectiveAppLanguage(language)),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      ),
    );
    final hosted = PushNotificationsHost(
      service: pushNotifications,
      child: ChatReverbHost(
        child: CallHost(
          navigatorKey: router.routerDelegate.navigatorKey,
          child: DeepLinksHost(
            coordinator: deepLinks,
            child: PhoneLanguageListener(child: app),
          ),
        ),
      ),
    );
    return currentUser == null
        ? BlocProvider(create: (_) => CurrentUserCubit()..load(), child: hosted)
        : BlocProvider.value(value: currentUser!, child: hosted);
  }
}
