import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/updates/app_update_host.dart';
import 'package:travibe/core/updates/play_updates.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/calls/cubit/call_cubit.dart';
import 'package:travibe/l10n/app_localizations.dart';

import '../../features/calls/call_fakes.dart';
import 'fake_play_updates.dart';

class _Calls extends CallCubit {
  _Calls()
    : super(
        repo: FakeCallsRepo(),
        ringer: FakeCallRinger(),
        notifications: FakeCallNotifications(),
      );
  late final CallState _idle = state;

  void call(bool active) => emit(
    active
        ? CallLive(
            peer: sara,
            conversationId: '42',
            phase: CallPhase.outgoing,
            outgoing: true,
            since: DateTime(2026),
            callId: callId,
            muted: false,
            reconnecting: false,
          )
        : _idle,
  );
}

void main() {
  late FakePlayUpdates play;
  late TravibeToastController toasts;
  late _Calls calls;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    play = FakePlayUpdates();
    toasts = TravibeToastController();
    calls = _Calls().._idle;
  });
  tearDown(() async {
    toasts.dispose();
    await calls.close();
  });

  Future<void> show(WidgetTester tester, {String language = 'en'}) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Column(
              children: [
                AppUpdateHost(toasts: toasts, calls: calls, play: play),
                ListenableBuilder(
                  listenable: toasts,
                  builder: (_, _) => toasts.current == null
                      ? const SizedBox()
                      : TravibeToastView(
                          data: toasts.current!.data,
                          onAction: toasts.current!.data.onAction,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  for (final (language, title, action) in [
    ('en', 'Update ready', 'Restart'),
    ('ar', 'التحديث جاهز', 'إعادة التشغيل'),
  ]) {
    testWidgets('the toast stays until Restart ($language)', (tester) async {
      play.update = available(0);
      await show(tester, language: language);
      expect(find.text(title), findsNothing);
      play.downloading.complete(true);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(minutes: 1));
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(play.calls, ['check', 'download', 'install']);
      expect(find.text(title), findsNothing);
    });
  }

  testWidgets('hidden during a call and back after it', (tester) async {
    play.update = const PlayUpdate(downloaded: true);
    await show(tester);
    expect(find.text('Update ready'), findsOneWidget);
    calls.call(true);
    await tester.pumpAndSettle();
    expect(find.text('Update ready'), findsNothing);
    calls.call(false);
    await tester.pumpAndSettle();
    expect(find.text('Update ready'), findsOneWidget);
  });

  testWidgets('started during a call, it waits for the end', (tester) async {
    play.update = available(5);
    calls.call(true);
    await show(tester);
    expect(play.calls, isEmpty);
    calls.call(false);
    await tester.pumpAndSettle();
    expect(play.calls, ['check', 'updateNow']);
  });

  testWidgets('waits in the background', (tester) async {
    play.update = available(5);
    final binding = tester.binding;
    addTearDown(
      () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await show(tester);
    expect(play.calls, isEmpty);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(play.calls, ['check', 'updateNow']);
  });
}
