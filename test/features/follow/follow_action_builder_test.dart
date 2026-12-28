import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/models/public_user_model.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import 'package:travibe/features/follow/widgets/follow_action_builder.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/l10n/l10n.dart';

class ButtonRepo extends FollowRepo {
  final result = Completer<PublicUserModel>();
  int calls = 0;
  @override
  Future<PublicUserModel> setFollowing(String id, bool following) {
    calls++;
    return result.future;
  }
}

// ScreenUtil: errors surface through TravibeToast, which sizes with it.
Widget buttons(FollowCubit cubit) => ScreenUtilInit(
  designSize: const Size(390, 844),
  builder: (_, _) => MaterialApp(
    home: BlocProvider.value(
      value: cubit,
      child: Scaffold(
        body: Column(
          children: [
            for (var i = 0; i < 2; i++)
              FollowActionBuilder(
                userId: '7',
                initialFollowing: false,
                builder: (context, relation, pending, onToggle) => TextButton(
                  onPressed: onToggle,
                  child: Text(pending ? 'Updating' : relation.label),
                ),
              ),
          ],
        ),
      ),
    ),
  ),
);
void main() {
  test('Arabic: buttons say you follow them; stats and lists keep their own '
      'word', () async {
    SharedPreferences.setMockInitialValues({
      'selected_language': 'ar',
      'language_chosen': true,
    });
    await PreferencesManager().init();
    addTearDown(() async {
      SharedPreferences.setMockInitialValues({});
      await PreferencesManager().init();
    });
    expect(FollowRelation.following.label, 'تتابعه');
    expect(L10n.current.followingTitle, 'يتابع');
  });
  testWidgets(
    'two occurrences share pending/confirmed state and disable duplicates',
    (tester) async {
      final repo = ButtonRepo();
      final cubit = FollowCubit(repo: repo);
      addTearDown(cubit.close);
      await tester.pumpWidget(buttons(cubit));
      expect(find.text('Follow'), findsNWidgets(2));
      await tester.tap(find.text('Follow').first);
      await tester.pump();
      expect(find.text('Updating'), findsNWidgets(2));
      for (final button in tester.widgetList<TextButton>(
        find.byType(TextButton),
      )) {
        expect(button.onPressed, isNull);
      }
      expect(repo.calls, 1);
      repo.result.complete(
        PublicUserModel.fromJson({'id': 7, 'is_following': 'true'}),
      );
      await tester.pump();
      expect(find.text('Following'), findsNWidgets(2));
    },
  );
  testWidgets(
    'backend error is shown once and shared confirmed state stays unchanged',
    (tester) async {
      final repo = ButtonRepo();
      final cubit = FollowCubit(repo: repo);
      addTearDown(cubit.close);
      await tester.pumpWidget(buttons(cubit));
      await tester.tap(find.text('Follow').first);
      await tester.pump();
      repo.result.completeError(
        ApiError(message: 'Cannot follow this user', statusCode: 422),
      );
      await tester.pump();
      expect(find.text('Follow'), findsNWidgets(2));
      expect(find.text('Cannot follow this user'), findsOneWidget);
      // Shared dark toast, not a white Material SnackBar.
      expect(find.byType(TravibeToastView), findsOneWidget);
      final bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.backgroundColor, Colors.transparent);
    },
  );

  testWidgets(
    'cards with a stale is_following read the shared seeded/confirmed state',
    (tester) async {
      // Home and Post screen cards use FollowActionBuilder with the post
      // author's own flag; the profile's confirmed state must win.
      final cubit = FollowCubit(repo: ButtonRepo());
      addTearDown(cubit.close);
      await tester.pumpWidget(buttons(cubit));
      expect(find.text('Follow'), findsNWidgets(2));
      cubit.seed('7', following: true);
      await tester.pump();
      expect(find.text('Following'), findsNWidgets(2));
      expect(find.text('Follow'), findsNothing);
    },
  );
}
