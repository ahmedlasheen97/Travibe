import 'dart:async';

import 'package:travibe/core/updates/play_updates.dart';

PlayUpdate available(int priority) => PlayUpdate(
  available: true,
  flexibleAllowed: true,
  immediateAllowed: true,
  priority: priority,
  versionCode: 9,
);

class FakePlayUpdates implements PlayUpdates {
  var update = const PlayUpdate();
  var supported = true;

  /// The call that throws.
  String? failing;
  void Function()? onCheck;
  final calls = <String>[];
  // Late: made inside the test's own zone.
  late final downloading = Completer<bool>();

  void _call(String name) {
    if (name != 'supported') calls.add(name);
    if (failing == name) throw StateError(name);
  }

  @override
  Future<bool> isSupported() async {
    _call('supported');
    return supported;
  }

  @override
  Future<PlayUpdate> check() async {
    _call('check');
    onCheck?.call();
    return update;
  }

  @override
  Future<bool> download() async {
    _call('download');
    return downloading.future;
  }

  @override
  Future<void> updateNow() async => _call('updateNow');

  @override
  Future<void> install() async => _call('install');
}
