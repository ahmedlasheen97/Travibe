import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/core/device/device_report_info.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/features/create_post/data/post_image.dart';
import 'package:travibe/features/create_post/data/post_image_picker.dart';
import 'package:travibe/features/profile/data/support_repo.dart';
import 'package:travibe/features/profile/screens/report_problem_screen.dart';

import 'package:travibe/core/widgets/travibe_toast.dart';

import '../../helpers/fake_network_images.dart' show transparentPng;
import '../../helpers/form_field_geometry.dart';

class _Picker extends PostImagePicker {
  final limits = <int>[];
  int rejected = 0;
  int next = 0;

  @override
  Future<PostImagePick> pickGallery({required int limit}) async {
    limits.add(limit);
    return PostImagePick([
      for (var i = 0; i < limit; i++)
        PostImage(
          localId: 'shot-${next++}',
          bytes: transparentPng,
          filename: 'shot.png',
          contentType: 'image/png',
        ),
    ], rejected: rejected);
  }
}

class _Device extends DeviceReportInfoSource {
  int reads = 0;

  @override
  Future<DeviceReportInfo> read() async {
    reads++;
    return const DeviceReportInfo(
      platform: 'ios',
      appVersion: '1.0.0+1',
      osVersion: '18.1',
      deviceModel: 'iPhone 15',
    );
  }
}

/// Records `POST bug-reports` bodies through the real [SupportRepo].
class _Api extends ApiService {
  final posts = <(String, Map<String, dynamic>)>[];

  @override
  Future<dynamic> post(String endpoint, Map<String, dynamic> data) async {
    posts.add((endpoint, data));
    return {
      'data': {'id': 1, 'status': 'open'},
    };
  }
}

class _Support extends SupportRepo {
  _Support() : super(apiService: _Api());

  final uploaded = <String>[];
  final reports = <Map<String, Object?>>[];
  Completer<void>? pending;
  Object? failure;

  @override
  Future<int> uploadScreenshot(
    PostImage image, {
    required bool Function() isActive,
    required CancelToken cancelToken,
  }) async {
    uploaded.add(image.localId);
    return 100 + uploaded.length;
  }

  @override
  Future<void> submitBugReport({
    required String description,
    DeviceReportInfo? device,
    List<int> mediaIds = const [],
  }) async {
    reports.add({
      'description': description,
      'device': device?.toJson(),
      'media_ids': mediaIds,
    });
    if (pending case final wait?) await wait.future;
    if (failure case final error?) throw error;
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('report-problem-test');
  });
  tearDown(() => PreferencesManager().clear());

  Future<void> show(
    WidgetTester tester,
    SupportRepo repo,
    _Picker picker, {
    _Device? device,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ReportProblemScreen(
                      repo: repo,
                      picker: picker,
                      device: device ?? _Device(),
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  ElevatedButton submit(WidgetTester tester) => tester.widget<ElevatedButton>(
    find.descendant(
      of: find.byKey(const ValueKey('submit-report')),
      matching: find.byType(ElevatedButton),
    ),
  );
  final description = find.byKey(const ValueKey('problem-description'));

  testWidgets('no category; Submit waits for a 10-character description', (
    tester,
  ) async {
    await show(tester, _Support(), _Picker());
    // The API has no category field.
    expect(find.text('Problem category'), findsNothing);
    expect(find.byKey(const ValueKey('problem-category')), findsNothing);
    expect(find.text('Report a Problem'), findsOneWidget);
    expect(find.text('Describe your problem'), findsOneWidget);
    expect(find.text('0/5000'), findsOneWidget);
    expect(submit(tester).onPressed, isNull);
    await tester.enterText(description, '   short   ');
    await tester.pump();
    expect(submit(tester).onPressed, isNull);
    await tester.enterText(description, 'Feed is empty');
    await tester.pump();
    expect(find.text('13/5000'), findsOneWidget);
    expect(submit(tester).onPressed, isNotNull);
    expect(
      tester
          .widget<TextField>(
            find.descendant(of: description, matching: find.byType(TextField)),
          )
          .cursorColor,
      Colors.white,
    );
  });

  testWidgets('description is capped at the API max length', (tester) async {
    await show(tester, _Support(), _Picker());
    await tester.enterText(description, 'x' * 5005);
    await tester.pump();
    expect(find.text('5000/5000'), findsOneWidget);
  });

  testWidgets('screenshots: picker limit, thumbnails, remove, max 5', (
    tester,
  ) async {
    final picker = _Picker();
    await show(tester, _Support(), picker);
    await tester.tap(find.byKey(const ValueKey('add-screenshot')));
    await tester.pumpAndSettle();
    expect(picker.limits, [5]);
    expect(find.byType(Image), findsNWidgets(5));
    // Full → the add button is gone.
    expect(find.byKey(const ValueKey('add-screenshot')), findsNothing);
    await tester.tap(find.bySemanticsLabel('Remove screenshot').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('screenshot-shot-0')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('add-screenshot')));
    await tester.pumpAndSettle();
    expect(picker.limits.last, 1);
    expect(find.byType(Image), findsNWidgets(5));
  });

  testWidgets('rejected photos show an error toast', (tester) async {
    final picker = _Picker()..rejected = 1;
    await show(tester, _Support(), picker);
    await tester.tap(find.byKey(const ValueKey('add-screenshot')));
    await tester.pumpAndSettle();
    expect(find.textContaining('up to 20 MB'), findsOneWidget);
  });

  testWidgets(
    'submit uploads screenshots, sends device info, green toast, pops',
    (tester) async {
      final repo = _Support()..pending = Completer<void>();
      final device = _Device();
      await show(tester, repo, _Picker(), device: device);
      await tester.enterText(description, '  Messages arrive late  ');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('add-screenshot')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('submit-report')));
      await tester.pump();
      // Loader is white and the button can't be pressed twice.
      expect(
        tester
            .widget<CupertinoActivityIndicator>(
              find.byType(CupertinoActivityIndicator),
            )
            .color,
        Colors.white,
      );
      expect(submit(tester).onPressed, isNull);
      repo.pending!.complete();
      await tester.pumpAndSettle();
      expect(repo.uploaded, ['shot-0', 'shot-1', 'shot-2', 'shot-3', 'shot-4']);
      expect(device.reads, 1);
      expect(repo.reports.single, {
        'description': 'Messages arrive late',
        'device': {
          'platform': 'ios',
          'app_version': '1.0.0+1',
          'os_version': '18.1',
          'device_model': 'iPhone 15',
        },
        'media_ids': [101, 102, 103, 104, 105],
      });
      expect(find.byType(ReportProblemScreen), findsNothing);
      expect(find.text('Thanks, we received your report'), findsOneWidget);
    },
  );

  testWidgets('a failure shows a red toast with Retry; Retry keeps the text '
      'and reuses uploads', (tester) async {
    final repo = _Support()
      ..failure = ApiError(message: 'Too many requests.', statusCode: 429);
    await show(tester, repo, _Picker());
    await tester.enterText(description, 'Broken upload flow');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('add-screenshot')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submit-report')));
    await tester.pumpAndSettle();
    expect(find.byType(ReportProblemScreen), findsOneWidget);
    final toast = tester.widget<TravibeToastView>(
      find.byType(TravibeToastView),
    );
    expect(toast.data.variant, TravibeToastVariant.error);
    expect(toast.data.message, 'Too many requests.');
    expect(toast.data.actionLabel, 'Retry');
    // What the user typed and picked is kept.
    expect(find.text('Broken upload flow'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(5));
    repo.failure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(repo.uploaded, hasLength(5));
    expect(repo.reports, hasLength(2));
    expect(repo.reports.last['description'], 'Broken upload flow');
    expect(find.byType(ReportProblemScreen), findsNothing);
    expect(find.text('Thanks, we received your report'), findsOneWidget);
  });

  testWidgets('a rejected media id uploads the screenshots again on retry', (
    tester,
  ) async {
    final repo = _Support()
      ..failure = ApiError(
        message: 'The selected media is invalid.',
        statusCode: 422,
        fieldErrors: {
          'media_ids.0': ['The selected media is invalid.'],
        },
      );
    await show(tester, repo, _Picker());
    await tester.enterText(description, 'Screens are blank');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('add-screenshot')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submit-report')));
    await tester.pumpAndSettle();
    repo.failure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(repo.uploaded, hasLength(10));
    expect(repo.reports.last['media_ids'], [106, 107, 108, 109, 110]);
  });

  test(
    'SupportRepo posts bug-reports with device fields and media ids',
    () async {
      final api = _Api();
      await SupportRepo(apiService: api).submitBugReport(
        description: 'App crashes on launch',
        device: const DeviceReportInfo(platform: 'android', osVersion: '15'),
        mediaIds: [7, 8],
      );
      await SupportRepo(
        apiService: api,
      ).submitBugReport(description: 'No device, no media');
      expect(api.posts.map((p) => p.$1), ['bug-reports', 'bug-reports']);
      expect(api.posts.first.$2, {
        'description': 'App crashes on launch',
        'platform': 'android',
        'os_version': '15',
        'media_ids': [7, 8],
      });
      expect(api.posts.last.$2, {'description': 'No device, no media'});
    },
  );

  testWidgets('fields are full width inside 20 padding on 375/390/430', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    await show(tester, _Support(), _Picker());
    await expectFormFieldGeometryOnPhones(tester);
    await tester.pumpWidget(const SizedBox());
  });
}
