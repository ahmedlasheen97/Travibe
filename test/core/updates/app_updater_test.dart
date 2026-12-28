import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/updates/app_updater.dart';
import 'package:travibe/core/updates/play_updates.dart';

import 'fake_play_updates.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakePlayUpdates play;
  var now = DateTime(2026, 12, 28, 23, 50);
  var canShow = true;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    play = FakePlayUpdates();
    now = DateTime(2026, 12, 28, 23, 50);
    canShow = true;
  });

  /// A cold start of the app.
  AppUpdater start() {
    final updater = AppUpdater(
      play: play,
      clock: () => now,
      canShow: () => canShow,
    );
    addTearDown(updater.dispose);
    return updater;
  }

  group('flexible', () {
    test('asks at most once a day, also after signing out', () async {
      play.update = available(0);
      await start().check();
      expect(play.calls, ['check', 'download']);
      await PreferencesManager().clearSession();
      play.calls.clear();
      await start().check();
      expect(play.calls, ['check']);
      now = now.add(const Duration(minutes: 20)); // The next day.
      play.calls.clear();
      await start().check();
      expect(play.calls, ['check', 'download']);
    });

    test('Later: nothing more until the next start', () async {
      play.update = available(3);
      final updater = start();
      await updater.check();
      play.downloading.complete(false);
      await pumpEventQueue();
      expect(updater.ready.value, isFalse);
      play.calls.clear();
      await updater.check();
      expect(play.calls, isEmpty);
    });

    test('downloaded, then Restart installs it', () async {
      play.update = available(0);
      final updater = start();
      await updater.check();
      expect(updater.ready.value, isFalse);
      play.downloading.complete(true);
      await pumpEventQueue();
      expect(updater.ready.value, isTrue);
      await updater.restart();
      expect(play.calls.last, 'install');
      expect(updater.ready.value, isFalse);
    });

    test('a download from an earlier start is offered for restart', () async {
      play.update = const PlayUpdate(inProgress: true, downloaded: true);
      final updater = start();
      await updater.check();
      expect(updater.ready.value, isTrue);
      expect(play.calls, ['check']);
    });

    test('a download still running is checked again on return', () async {
      play.update = const PlayUpdate(inProgress: true, immediateAllowed: true);
      final updater = start();
      await updater.check();
      expect(updater.ready.value, isFalse);
      play.update = const PlayUpdate(inProgress: true, downloaded: true);
      await updater.check();
      expect(updater.ready.value, isTrue);
      expect(play.calls, ['check', 'check']);
    });
  });

  group('forced', () {
    for (final (priority, forced) in [(3, false), (4, true), (5, true)]) {
      test('priority $priority: ${forced ? 'forced' : 'flexible'}', () async {
        play.update = available(priority);
        await start().check();
        expect(play.calls, ['check', forced ? 'updateNow' : 'download']);
      });
    }

    test('comes back on every start, the same day too', () async {
      play.update = available(5);
      for (var i = 0; i < 2; i++) {
        play.calls.clear();
        await start().check();
        expect(play.calls, ['check', 'updateNow']);
      }
      // Started, then the app was closed: Play reports no priority any more.
      play.update = const PlayUpdate(
        inProgress: true,
        immediateAllowed: true,
        versionCode: 9,
      );
      play.calls.clear();
      await start().check();
      expect(play.calls, ['check', 'updateNow']);
    });

    test('is flexible when Play does not allow the full screen', () async {
      play.update = const PlayUpdate(
        available: true,
        flexibleAllowed: true,
        priority: 5,
        versionCode: 9,
      );
      await start().check();
      expect(play.calls, ['check', 'download']);
    });
  });

  group('silent', () {
    test('no update', () async {
      await start().check();
      expect(play.calls, ['check']);
    });

    test('not supported: Play is never contacted', () async {
      play
        ..supported = false
        ..update = available(5);
      final updater = start();
      await updater.check();
      await updater.check();
      expect(play.calls, isEmpty);
    });

    test('waits while a call is active', () async {
      play.update = available(5);
      canShow = false;
      final updater = start();
      await updater.check();
      expect(play.calls, isEmpty);
      canShow = true;
      await updater.check();
      expect(play.calls, ['check', 'updateNow']);
    });

    test('a call that starts during the check wins', () async {
      play
        ..update = available(5)
        ..onCheck = () => canShow = false;
      await start().check();
      expect(play.calls, ['check']);
    });

    for (final step in ['supported', 'check', 'download', 'updateNow']) {
      test('$step fails', () async {
        play
          ..update = available(step == 'updateNow' ? 5 : 0)
          ..failing = step;
        final updater = start();
        await updater.check();
        await pumpEventQueue();
        expect(updater.ready.value, isFalse);
      });
    }

    test('install fails', () async {
      play
        ..update = const PlayUpdate(downloaded: true)
        ..failing = 'install';
      final updater = start();
      await updater.check();
      await updater.restart();
      expect(play.calls.last, 'install');
    });
  });

  group('only a Play install on a real Android phone in release', () {
    Future<bool> supported({
      bool release = true,
      String? installer = GooglePlayUpdates.playStore,
      bool physical = true,
      TargetPlatform platform = TargetPlatform.android,
    }) async {
      debugDefaultTargetPlatformOverride = platform;
      try {
        return await GooglePlayUpdates(
          release: release,
          installer: () async => installer,
          physicalDevice: () async => physical,
        ).isSupported();
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }

    test('cases', () async {
      expect(await supported(), isTrue);
      expect(await supported(release: false), isFalse);
      expect(await supported(installer: null), isFalse);
      expect(
        await supported(installer: 'com.google.android.packageinstaller'),
        isFalse,
      );
      expect(await supported(physical: false), isFalse);
      expect(await supported(platform: TargetPlatform.iOS), isFalse);
    });

    test('a debug or test run reads nothing from the phone', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(await const GooglePlayUpdates().isSupported(), isFalse);
    });
  });

  group("Play's answer", () {
    const channel = MethodChannel('de.ffuf.in_app_update/methods');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('is read, and "No thanks" is not a download', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'startFlexibleUpdate') {
          throw PlatformException(code: 'USER_DENIED_UPDATE');
        }
        return {
          'updateAvailability': 2,
          'immediateAllowed': true,
          'immediateAllowedPreconditions': <int>[],
          'flexibleAllowed': false,
          'flexibleAllowedPreconditions': <int>[],
          'availableVersionCode': 12,
          'installStatus': 11,
          'packageName': 'com.travibeapp.app',
          'clientVersionStalenessDays': null,
          'updatePriority': 4,
        };
      });
      final update = await const GooglePlayUpdates().check();
      expect(update.available, isTrue);
      expect(update.inProgress, isFalse);
      expect(update.downloaded, isTrue);
      expect(update.immediateAllowed, isTrue);
      expect(update.flexibleAllowed, isFalse);
      expect((update.priority, update.versionCode), (4, 12));
      expect(await const GooglePlayUpdates().download(), isFalse);
    });
  });
}
